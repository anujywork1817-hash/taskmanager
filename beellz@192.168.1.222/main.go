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

		// tasks — all authenticated users
		api.GET("/tasks", handlers.GetTasks)
		api.GET("/tasks/:id", handlers.GetTask)
		api.POST("/tasks/:id/start", handlers.StartTask)
		api.POST("/tasks/:id/complete", handlers.CompleteTask)

		// stats & leaderboard
		api.GET("/stats", handlers.GetStats)
		api.GET("/leaderboard", handlers.GetLeaderboard)
		api.GET("/coins/history", handlers.GetCoinHistory)

		// work logs — employees write, admin reads all
		api.POST("/work-logs", handlers.SaveWorkLog)
		api.GET("/work-logs", handlers.GetMyWorkLogs)

		// admin only
		admin := api.Group("", middleware.AdminRequired())
		{
			// task management
			admin.POST("/tasks", handlers.CreateTask)
			admin.PUT("/tasks/:id", handlers.UpdateTask)
			admin.DELETE("/tasks/:id", handlers.DeleteTask)

			// employee management
			admin.POST("/users", handlers.CreateEmployee)
			admin.GET("/users", handlers.GetUsers)
			admin.GET("/users/:id", handlers.GetUser)
			admin.PUT("/users/:id", handlers.UpdateUser)
			admin.DELETE("/users/:id", handlers.DeactivateUser)

			// coin config
			admin.GET("/config", handlers.GetConfig)
			admin.PUT("/config", handlers.UpdateConfig)

			// admin: view all work logs
			admin.GET("/work-logs/all", handlers.GetAllWorkLogs)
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
