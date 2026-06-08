package database

import (
	"log"
	"taskmanager/models"

	"github.com/glebarez/sqlite"
	"golang.org/x/crypto/bcrypt"
	"gorm.io/gorm"
	"gorm.io/gorm/logger"
)

var DB *gorm.DB

func Init() {
	var err error
	DB, err = gorm.Open(sqlite.Open("taskmanager.db"), &gorm.Config{
		Logger: logger.Default.LogMode(logger.Silent),
	})
	if err != nil {
		log.Fatal("Failed to connect to database:", err)
	}

	err = DB.AutoMigrate(
		&models.User{},
		&models.Task{},
		&models.CoinTransaction{},
		&models.CoinConfig{},
		&models.WorkLog{},
		&models.Attendance{},
	)
	if err != nil {
		log.Fatal("Failed to migrate database:", err)
	}

	// seed default coin config
	var count int64
	DB.Model(&models.CoinConfig{}).Count(&count)
	if count == 0 {
		DB.Create(&models.CoinConfig{
			BaseCoinsPerTask:     10,
			EarlyCompletionBonus: 5,
			LateDeductionPerDay:  2,
			UrgentTaskMultiplier: 3,
			HighTaskMultiplier:   2,
			MediumTaskMultiplier: 1,
			MaxDeductionPercent:  50,
		})
	}

	// seed default admin user
	var userCount int64
	DB.Model(&models.User{}).Where("role = ?", models.RoleAdmin).Count(&userCount)
	if userCount == 0 {
		hash, _ := bcrypt.GenerateFromPassword([]byte("admin123"), bcrypt.DefaultCost)
		DB.Create(&models.User{
			Name:       "Admin",
			Email:      "admin@company.com",
			Password:   string(hash),
			Role:       models.RoleAdmin,
			Department: "Management",
			IsActive:   true,
		})
		log.Println("Default admin created: admin@company.com / admin123")
	}

	log.Println("Database initialized successfully")
}
