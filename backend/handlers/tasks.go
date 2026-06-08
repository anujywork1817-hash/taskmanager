package handlers

import (
	"net/http"
	"taskmanager/database"
	"taskmanager/models"
	"time"

	"github.com/gin-gonic/gin"
	gormlib "gorm.io/gorm"
)

type CreateTaskRequest struct {
	Title       string          `json:"title" binding:"required"`
	Description string          `json:"description"`
	Priority    models.Priority `json:"priority"`
	AssigneeID  uint            `json:"assignee_id" binding:"required"`
	Deadline    time.Time       `json:"deadline" binding:"required"`
	Tags        string          `json:"tags"`
	Notes       string          `json:"notes"`
}

type UpdateTaskRequest struct {
	Title       string          `json:"title"`
	Description string          `json:"description"`
	Priority    models.Priority `json:"priority"`
	AssigneeID  uint            `json:"assignee_id"`
	Deadline    *time.Time      `json:"deadline"`
	Tags        string          `json:"tags"`
	Notes       string          `json:"notes"`
}

func GetTasks(c *gin.Context) {
	userID, _ := c.Get("userID")
	role, _ := c.Get("role")

	query := database.DB.Preload("Assignee").Preload("AssignedBy")

	if role == models.RoleEmployee {
		query = query.Where("assignee_id = ?", userID)
	}
	if status := c.Query("status"); status != "" {
		query = query.Where("status = ?", status)
	}
	if priority := c.Query("priority"); priority != "" {
		query = query.Where("priority = ?", priority)
	}
	if assignee := c.Query("assignee_id"); assignee != "" {
		query = query.Where("assignee_id = ?", assignee)
	}

	var tasks []models.Task
	query.Order("deadline asc").Find(&tasks)

	now := time.Now()
	for i := range tasks {
		if tasks[i].Status != models.StatusCompleted && tasks[i].Deadline.Before(now) {
			tasks[i].Status = models.StatusOverdue
			database.DB.Save(&tasks[i])
		}
	}

	c.JSON(http.StatusOK, tasks)
}

func GetTask(c *gin.Context) {
	id := c.Param("id")
	var task models.Task
	if err := database.DB.Preload("Assignee").Preload("AssignedBy").First(&task, id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Task not found"})
		return
	}
	c.JSON(http.StatusOK, task)
}

func CreateTask(c *gin.Context) {
	var req CreateTaskRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	assignerID, _ := c.Get("userID")
	if req.Priority == "" {
		req.Priority = models.PriorityMedium
	}

	task := models.Task{
		Title:        req.Title,
		Description:  req.Description,
		Priority:     req.Priority,
		AssigneeID:   req.AssigneeID,
		AssignedByID: assignerID.(uint),
		Deadline:     req.Deadline,
		Status:       models.StatusPending,
		Tags:         req.Tags,
		Notes:        req.Notes,
	}

	if err := database.DB.Create(&task).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to create task"})
		return
	}

	// Log activity
	models.LogActivity(database.DB, "info", 
		"New task created", 
		"\""+task.Title+"\" assigned to team member", 
		nil)

	database.DB.Preload("Assignee").Preload("AssignedBy").First(&task, task.ID)
	c.JSON(http.StatusCreated, task)
}

func UpdateTask(c *gin.Context) {
	id := c.Param("id")
	var task models.Task
	if err := database.DB.First(&task, id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Task not found"})
		return
	}
	if task.Status == models.StatusCompleted {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Cannot edit a completed task"})
		return
	}

	var req UpdateTaskRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	if req.Title != "" {
		task.Title = req.Title
	}
	if req.Description != "" {
		task.Description = req.Description
	}
	if req.Priority != "" {
		task.Priority = req.Priority
	}
	if req.AssigneeID != 0 {
		task.AssigneeID = req.AssigneeID
	}
	if req.Deadline != nil {
		task.Deadline = *req.Deadline
	}
	if req.Tags != "" {
		task.Tags = req.Tags
	}
	if req.Notes != "" {
		task.Notes = req.Notes
	}

	database.DB.Save(&task)
	database.DB.Preload("Assignee").Preload("AssignedBy").First(&task, task.ID)
	c.JSON(http.StatusOK, task)
}

// Employee starts working on a task
func StartTask(c *gin.Context) {
	id := c.Param("id")
	userID, _ := c.Get("userID")
	role, _ := c.Get("role")

	var task models.Task
	if err := database.DB.First(&task, id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Task not found"})
		return
	}
	if role == models.RoleEmployee && task.AssigneeID != userID.(uint) {
		c.JSON(http.StatusForbidden, gin.H{"error": "Not your task"})
		return
	}
	if task.Status != models.StatusPending {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Task cannot be started (current status: " + string(task.Status) + ")"})
		return
	}

	now := time.Now()
	task.StartedAt = &now
	task.Status = models.StatusInProgress
	database.DB.Save(&task)

	database.DB.Preload("Assignee").Preload("AssignedBy").First(&task, task.ID)
	c.JSON(http.StatusOK, task)
}

func CompleteTask(c *gin.Context) {
	id := c.Param("id")
	userID, _ := c.Get("userID")
	role, _ := c.Get("role")

	var task models.Task
	if err := database.DB.First(&task, id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Task not found"})
		return
	}
	if role == models.RoleEmployee && task.AssigneeID != userID.(uint) {
		c.JSON(http.StatusForbidden, gin.H{"error": "Not your task"})
		return
	}
	if task.Status == models.StatusCompleted {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Task already completed"})
		return
	}

	var req struct {
		CompletionNotes string `json:"completion_notes"`
	}
	c.ShouldBindJSON(&req)

	now := time.Now()
	// auto-set started if not set
	if task.StartedAt == nil {
		task.StartedAt = &task.CreatedAt
	}
	task.CompletionNotes = req.CompletionNotes
	task.CompletedAt = &now
	task.Status = models.StatusCompleted

	var config models.CoinConfig
	database.DB.First(&config)

	coins, deducted, earlyBonus := calculateCoins(&task, &config, now)
	task.CoinsRewarded = coins
	task.PointsDeducted = deducted
	task.EarlyBonus = earlyBonus

	database.DB.Save(&task)

	netCoins := coins - deducted
	database.DB.Model(&models.User{}).Where("id = ?", task.AssigneeID).
		UpdateColumn("total_coins", gormlib.Expr("total_coins + ?", netCoins))

	desc := "Task completed on time"
	if earlyBonus {
		desc = "Task completed early — bonus awarded!"
	} else if deducted > 0 {
		desc = "Task completed late — deduction applied"
	}

	taskID := task.ID
	database.DB.Create(&models.CoinTransaction{
		UserID:      task.AssigneeID,
		TaskID:      &taskID,
		Amount:      netCoins,
		Type:        "earn",
		Description: desc,
	})

	// Log activity
	models.LogActivity(database.DB, "success", 
		task.Assignee.Name+" completed task", 
		"\""+task.Title+"\" finished ("+desc+")", 
		&task.AssigneeID)

	database.DB.Preload("Assignee").Preload("AssignedBy").First(&task, task.ID)
	c.JSON(http.StatusOK, gin.H{
		"task":        task,
		"coins":       coins,
		"deducted":    deducted,
		"net":         netCoins,
		"early_bonus": earlyBonus,
	})
}

func DeleteTask(c *gin.Context) {
	id := c.Param("id")
	var task models.Task
	if err := database.DB.First(&task, id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Task not found"})
		return
	}
	database.DB.Delete(&task)
	c.JSON(http.StatusOK, gin.H{"message": "Task deleted"})
}

func calculateCoins(task *models.Task, config *models.CoinConfig, completedAt time.Time) (coins, deducted int, earlyBonus bool) {
	multiplier := config.MediumTaskMultiplier
	switch task.Priority {
	case models.PriorityUrgent:
		multiplier = config.UrgentTaskMultiplier
	case models.PriorityHigh:
		multiplier = config.HighTaskMultiplier
	case models.PriorityLow:
		multiplier = 1
	}

	base := config.BaseCoinsPerTask * multiplier

	if completedAt.Before(task.Deadline) {
		hoursEarly := task.Deadline.Sub(completedAt).Hours()
		if hoursEarly >= 24 {
			earlyBonus = true
			base += config.EarlyCompletionBonus * multiplier
		}
		coins = base
	} else {
		daysLate := int(completedAt.Sub(task.Deadline).Hours()/24) + 1
		deduction := config.LateDeductionPerDay * daysLate
		maxDeduction := base * config.MaxDeductionPercent / 100
		if deduction > maxDeduction {
			deduction = maxDeduction
		}
		coins = base
		deducted = deduction
	}
	return
}
