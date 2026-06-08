package handlers

import (
	"fmt"
	"net/http"
	"taskmanager/database"
	"taskmanager/models"
	"time"

	"github.com/gin-gonic/gin"
)

type PeriodStats struct {
	Period              string                       `json:"period"`
	TotalTasks          int64                        `json:"total_tasks"`
	CompletedTasks      int64                        `json:"completed_tasks"`
	PendingTasks        int64                        `json:"pending_tasks"`
	OverdueTasks        int64                        `json:"overdue_tasks"`
	InProgressTasks     int64                        `json:"in_progress_tasks"`
	OnTimeTasks         int64                        `json:"on_time_tasks"`
	LateTasks           int64                        `json:"late_tasks"`
	TotalCoins          int64                        `json:"total_coins"`
	OnTimeRate          float64                      `json:"on_time_rate"`
	MonthlyPerformance  []models.MonthlyPerformance  `json:"monthly_performance"`
}

func GetStats(c *gin.Context) {
	userID, _ := c.Get("userID")
	role, _ := c.Get("role")
	period := c.Query("period")

	since := periodStart(period)

	var stats PeriodStats
	stats.Period = period

	if role == models.RoleEmployee {
		uid := userID.(uint)
		database.DB.Model(&models.Task{}).Where("assignee_id = ? AND created_at >= ?", uid, since).Count(&stats.TotalTasks)
		database.DB.Model(&models.Task{}).Where("assignee_id = ? AND status = ? AND completed_at >= ?", uid, models.StatusCompleted, since).Count(&stats.CompletedTasks)
		database.DB.Model(&models.Task{}).Where("assignee_id = ? AND status IN ? AND created_at >= ?", uid, []string{"pending", "in_progress"}, since).Count(&stats.PendingTasks)
		database.DB.Model(&models.Task{}).Where("assignee_id = ? AND status = ? AND created_at >= ?", uid, models.StatusOverdue, since).Count(&stats.OverdueTasks)
		database.DB.Model(&models.Task{}).Where("assignee_id = ? AND status = ? AND created_at >= ?", uid, models.StatusInProgress, since).Count(&stats.InProgressTasks)
		database.DB.Model(&models.Task{}).Where("assignee_id = ? AND status = ? AND completed_at >= ? AND completed_at <= deadline", uid, models.StatusCompleted, since).Count(&stats.OnTimeTasks)
		stats.LateTasks = stats.CompletedTasks - stats.OnTimeTasks
		var coinSum struct{ Sum int64 }
		database.DB.Model(&models.CoinTransaction{}).Select("COALESCE(SUM(amount),0) as sum").Where("user_id = ? AND created_at >= ?", uid, since).Scan(&coinSum)
		stats.TotalCoins = coinSum.Sum
		stats.MonthlyPerformance = getMonthlyPerformanceForUser(uid)
	} else {
		database.DB.Model(&models.Task{}).Where("created_at >= ?", since).Count(&stats.TotalTasks)
		database.DB.Model(&models.Task{}).Where("status = ? AND completed_at >= ?", models.StatusCompleted, since).Count(&stats.CompletedTasks)
		database.DB.Model(&models.Task{}).Where("status IN ? AND created_at >= ?", []string{"pending", "in_progress"}, since).Count(&stats.PendingTasks)
		database.DB.Model(&models.Task{}).Where("status = ? AND created_at >= ?", models.StatusOverdue, since).Count(&stats.OverdueTasks)
		database.DB.Model(&models.Task{}).Where("status = ? AND created_at >= ?", models.StatusInProgress, since).Count(&stats.InProgressTasks)
		database.DB.Model(&models.Task{}).Where("status = ? AND completed_at >= ? AND completed_at <= deadline", models.StatusCompleted, since).Count(&stats.OnTimeTasks)
		stats.LateTasks = stats.CompletedTasks - stats.OnTimeTasks
		var coinSum struct{ Sum int64 }
		database.DB.Model(&models.CoinTransaction{}).Select("COALESCE(SUM(amount),0) as sum").Where("created_at >= ?", since).Scan(&coinSum)
		stats.TotalCoins = coinSum.Sum
		stats.MonthlyPerformance = getMonthlyPerformanceAll()
	}

	if stats.CompletedTasks > 0 {
		stats.OnTimeRate = float64(stats.OnTimeTasks) / float64(stats.CompletedTasks) * 100
	}

	c.JSON(http.StatusOK, stats)
}

func GetLeaderboard(c *gin.Context) {
	period := c.Query("period")
	since := periodStart(period)

	var users []models.User
	database.DB.Where("is_active = ? AND role = ?", true, models.RoleEmployee).Find(&users)

	var entries []models.LeaderboardEntry
	for _, u := range users {
		var completed, onTime int64
		database.DB.Model(&models.Task{}).Where("assignee_id = ? AND status = ? AND completed_at >= ?", u.ID, models.StatusCompleted, since).Count(&completed)
		database.DB.Model(&models.Task{}).Where("assignee_id = ? AND status = ? AND completed_at >= ? AND completed_at <= deadline", u.ID, models.StatusCompleted, since).Count(&onTime)

		var coinSum struct{ Sum int64 }
		database.DB.Model(&models.CoinTransaction{}).Select("COALESCE(SUM(amount),0) as sum").Where("user_id = ? AND created_at >= ?", u.ID, since).Scan(&coinSum)

		late := completed - onTime
		rate := 0.0
		if completed > 0 {
			rate = float64(onTime) / float64(completed) * 100
		}

		entries = append(entries, models.LeaderboardEntry{
			UserID:     u.ID,
			Name:       u.Name,
			Department: u.Department,
			TotalCoins: int(coinSum.Sum),
			TasksDone:  int(completed),
			OnTime:     int(onTime),
			Late:       int(late),
			OnTimeRate: rate,
		})
	}

	// sort by coins desc, then tasks done
	for i := 0; i < len(entries); i++ {
		for j := i + 1; j < len(entries); j++ {
			if entries[j].TotalCoins > entries[i].TotalCoins ||
				(entries[j].TotalCoins == entries[i].TotalCoins && entries[j].TasksDone > entries[i].TasksDone) {
				entries[i], entries[j] = entries[j], entries[i]
			}
		}
	}
	for i := range entries {
		entries[i].Rank = i + 1
	}

	c.JSON(http.StatusOK, entries)
}

func GetCoinHistory(c *gin.Context) {
	userID, _ := c.Get("userID")
	role, _ := c.Get("role")

	targetID := userID.(uint)
	if role == models.RoleAdmin {
		if id := c.Query("user_id"); id != "" {
			var u models.User
			if err := database.DB.First(&u, id).Error; err == nil {
				targetID = u.ID
			}
		}
	}

	var transactions []models.CoinTransaction
	database.DB.Preload("Task").Where("user_id = ?", targetID).Order("created_at desc").Limit(100).Find(&transactions)
	c.JSON(http.StatusOK, transactions)
}

func GetConfig(c *gin.Context) {
	var config models.CoinConfig
	database.DB.First(&config)
	c.JSON(http.StatusOK, config)
}

func UpdateConfig(c *gin.Context) {
	var config models.CoinConfig
	database.DB.First(&config)

	var req models.CoinConfig
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	if req.BaseCoinsPerTask > 0 {
		config.BaseCoinsPerTask = req.BaseCoinsPerTask
	}
	if req.EarlyCompletionBonus >= 0 {
		config.EarlyCompletionBonus = req.EarlyCompletionBonus
	}
	if req.LateDeductionPerDay >= 0 {
		config.LateDeductionPerDay = req.LateDeductionPerDay
	}
	if req.UrgentTaskMultiplier > 0 {
		config.UrgentTaskMultiplier = req.UrgentTaskMultiplier
	}
	if req.HighTaskMultiplier > 0 {
		config.HighTaskMultiplier = req.HighTaskMultiplier
	}
	if req.MediumTaskMultiplier > 0 {
		config.MediumTaskMultiplier = req.MediumTaskMultiplier
	}
	if req.MaxDeductionPercent > 0 {
		config.MaxDeductionPercent = req.MaxDeductionPercent
	}

	// Office settings — always overwrite (empty string or zero are valid values)
	config.OfficeWifi = req.OfficeWifi
	config.OfficeLat = req.OfficeLat
	config.OfficeLng = req.OfficeLng
	if req.OfficeRadius > 0 {
		config.OfficeRadius = req.OfficeRadius
	}

	database.DB.Save(&config)

	// Log activity
	models.LogActivity(database.DB, "info", "Config Updated", "Admin updated coin reward multipliers", nil)

	c.JSON(http.StatusOK, config)
}

func GetRecentActivity(c *gin.Context) {
	var activities []models.Activity
	database.DB.Order("created_at desc").Limit(10).Find(&activities)
	c.JSON(http.StatusOK, activities)
}

func periodStart(period string) time.Time {
	now := time.Now()
	switch period {
	case "3months":
		return now.AddDate(0, -3, 0)
	case "6months":
		return now.AddDate(0, -6, 0)
	case "year":
		return now.AddDate(-1, 0, 0)
	default:
		return now.AddDate(0, -1, 0)
	}
}

func getMonthlyPerformanceForUser(userID uint) []models.MonthlyPerformance {
	var result []models.MonthlyPerformance
	for i := 5; i >= 0; i-- {
		t := time.Now().AddDate(0, -i, 0)
		start := time.Date(t.Year(), t.Month(), 1, 0, 0, 0, 0, t.Location())
		end := start.AddDate(0, 1, 0)

		var done, onTime int64
		database.DB.Model(&models.Task{}).Where("assignee_id = ? AND status = ? AND completed_at >= ? AND completed_at < ?", userID, models.StatusCompleted, start, end).Count(&done)
		database.DB.Model(&models.Task{}).Where("assignee_id = ? AND status = ? AND completed_at >= ? AND completed_at < ? AND completed_at <= deadline", userID, models.StatusCompleted, start, end).Count(&onTime)

		var coinSum struct{ Sum int64 }
		database.DB.Model(&models.CoinTransaction{}).Select("COALESCE(SUM(amount),0) as sum").Where("user_id = ? AND created_at >= ? AND created_at < ?", userID, start, end).Scan(&coinSum)

		rate := 0.0
		if done > 0 {
			rate = float64(onTime) / float64(done) * 100
		}

		result = append(result, models.MonthlyPerformance{
			Month:       fmt.Sprintf("%s %d", t.Month().String()[:3], t.Year()),
			TasksDone:   done,
			OnTime:      onTime,
			Late:        done - onTime,
			CoinsEarned: coinSum.Sum,
			OnTimeRate:  rate,
		})
	}
	return result
}

func getMonthlyPerformanceAll() []models.MonthlyPerformance {
	var result []models.MonthlyPerformance
	for i := 5; i >= 0; i-- {
		t := time.Now().AddDate(0, -i, 0)
		start := time.Date(t.Year(), t.Month(), 1, 0, 0, 0, 0, t.Location())
		end := start.AddDate(0, 1, 0)

		var done, onTime int64
		database.DB.Model(&models.Task{}).Where("status = ? AND completed_at >= ? AND completed_at < ?", models.StatusCompleted, start, end).Count(&done)
		database.DB.Model(&models.Task{}).Where("status = ? AND completed_at >= ? AND completed_at < ? AND completed_at <= deadline", models.StatusCompleted, start, end).Count(&onTime)

		var coinSum struct{ Sum int64 }
		database.DB.Model(&models.CoinTransaction{}).Select("COALESCE(SUM(amount),0) as sum").Where("created_at >= ? AND created_at < ?", start, end).Scan(&coinSum)

		rate := 0.0
		if done > 0 {
			rate = float64(onTime) / float64(done) * 100
		}

		result = append(result, models.MonthlyPerformance{
			Month:       fmt.Sprintf("%s %d", t.Month().String()[:3], t.Year()),
			TasksDone:   done,
			OnTime:      onTime,
			Late:        done - onTime,
			CoinsEarned: coinSum.Sum,
			OnTimeRate:  rate,
		})
	}
	return result
}
