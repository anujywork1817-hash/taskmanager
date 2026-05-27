package handlers

import (
	"net/http"
	"taskmanager/database"
	"taskmanager/models"

	"github.com/gin-gonic/gin"
)

// POST /api/work-logs  — create or update a day's log (upsert by user + date)
func SaveWorkLog(c *gin.Context) {
	userID, _ := c.Get("userID")

	var req struct {
		Date    string `json:"date" binding:"required"`
		Content string `json:"content" binding:"required"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	var wlog models.WorkLog
	result := database.DB.Where("user_id = ? AND date = ?", userID, req.Date).First(&wlog)
	if result.Error != nil {
		wlog = models.WorkLog{UserID: userID.(uint), Date: req.Date, Content: req.Content}
		database.DB.Create(&wlog)
	} else {
		wlog.Content = req.Content
		database.DB.Save(&wlog)
	}

	c.JSON(http.StatusOK, wlog)
}

// GET /api/work-logs  — my logs (optionally filter by ?date=YYYY-MM-DD)
func GetMyWorkLogs(c *gin.Context) {
	userID, _ := c.Get("userID")

	query := database.DB.Where("user_id = ?", userID)
	if date := c.Query("date"); date != "" {
		query = query.Where("date = ?", date)
	}

	var logs []models.WorkLog
	query.Order("date desc").Limit(60).Find(&logs)
	c.JSON(http.StatusOK, logs)
}

// GET /api/work-logs/all  — admin: all employees' logs (?date=YYYY-MM-DD &user_id=N)
func GetAllWorkLogs(c *gin.Context) {
	query := database.DB.Preload("User")

	if date := c.Query("date"); date != "" {
		query = query.Where("date = ?", date)
	}
	if uid := c.Query("user_id"); uid != "" {
		query = query.Where("user_id = ?", uid)
	}

	var logs []models.WorkLog
	query.Order("date desc, user_id asc").Limit(200).Find(&logs)
	c.JSON(http.StatusOK, logs)
}
