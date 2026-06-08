package main

import (
	"log"
	"os"
	"taskmanager/database"
	"taskmanager/handlers"
	"taskmanager/middleware"

	"github.com/gin-contrib/cors"
	"github.com/gin-gonic/gin"
)

func main() {
	database.Init()

	r := gin.Default()

	r.Use(cors.New(cors.Config{
		AllowOrigins:     []string{"*"},
		AllowMethods:     []string{"GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"},
		AllowHeaders:     []string{"Origin", "Content-Type", "Authorization"},
		ExposeHeaders:    []string{"Content-Length"},
		AllowCredentials: true,
	}))

	// public routes — login only, no public registration
	auth := r.Group("/api/auth")
	{
		auth.POST("/login", handlers.Login)
	}

	// protected routes
	api := r.Group("/api", middleware.AuthRequired())
{
    api.GET("/me", handlers.GetMe)

    // tasks
    api.GET("/tasks", handlers.GetTasks)
    api.GET("/tasks/:id", handlers.GetTask)
    api.POST("/tasks/:id/start", handlers.StartTask)
    api.POST("/tasks/:id/complete", handlers.CompleteTask)

    // stats & leaderboard
    api.GET("/stats", handlers.GetStats)
    api.GET("/leaderboard", handlers.GetLeaderboard)
    api.GET("/coins/history", handlers.GetCoinHistory)

    // work logs
    api.POST("/work-logs", handlers.SaveWorkLog)
    api.GET("/work-logs", handlers.GetMyWorkLogs)

    // ✅ attendance routes (ADD THESE)
    api.POST("/attendance/checkin", handlers.CheckIn)
    api.POST("/attendance/checkout", handlers.CheckOut)
    api.GET("/attendance/today", handlers.GetTodayAttendance)
    api.GET("/attendance/my", handlers.GetMyAttendance)

    admin := api.Group("", middleware.AdminRequired())
    {
        // ... existing admin routes ...

        // ✅ admin attendance (ADD THIS)
        admin.GET("/attendance", handlers.GetAllAttendance)
    }
}

	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}

	log.Printf("TaskManager API running on :%s", port)
	if err := r.Run(":" + port); err != nil {
		log.Fatal(err)
	}
}
