package models

import (
	"time"

	"gorm.io/gorm"
)

type Role string

const (
	RoleAdmin    Role = "admin"
	RoleEmployee Role = "employee"
)

type TaskStatus string

const (
	StatusPending    TaskStatus = "pending"
	StatusInProgress TaskStatus = "in_progress"
	StatusCompleted  TaskStatus = "completed"
	StatusOverdue    TaskStatus = "overdue"
)

type Priority string

const (
	PriorityLow    Priority = "low"
	PriorityMedium Priority = "medium"
	PriorityHigh   Priority = "high"
	PriorityUrgent Priority = "urgent"
)

type User struct {
	gorm.Model
	Name       string `json:"name" gorm:"not null"`
	Email      string `json:"email" gorm:"uniqueIndex;not null"`
	Password   string `json:"-" gorm:"not null"`
	Role       Role   `json:"role" gorm:"default:'employee'"`
	Department string `json:"department"`
	AvatarURL  string `json:"avatar_url"`
	TotalCoins int    `json:"total_coins" gorm:"default:0"`
	IsActive   bool   `json:"is_active" gorm:"default:true"`
	Tasks      []Task `json:"tasks,omitempty" gorm:"foreignKey:AssigneeID"`
}

type Task struct {
	gorm.Model
	Title           string     `json:"title" gorm:"not null"`
	Description     string     `json:"description"`
	Priority        Priority   `json:"priority" gorm:"default:'medium'"`
	Status          TaskStatus `json:"status" gorm:"default:'pending'"`
	AssigneeID      uint       `json:"assignee_id"`
	AssignedByID    uint       `json:"assigned_by_id"`
	Assignee        *User      `json:"assignee,omitempty" gorm:"foreignKey:AssigneeID"`
	AssignedBy      *User      `json:"assigned_by,omitempty" gorm:"foreignKey:AssignedByID"`
	Deadline        time.Time  `json:"deadline"`
	StartedAt       *time.Time `json:"started_at"`
	CompletedAt     *time.Time `json:"completed_at"`
	CoinsRewarded   int        `json:"coins_rewarded" gorm:"default:0"`
	PointsDeducted  int        `json:"points_deducted" gorm:"default:0"`
	Tags            string     `json:"tags"`
	Notes           string     `json:"notes"`
	CompletionNotes string     `json:"completion_notes" gorm:"type:text"`
	EarlyBonus      bool       `json:"early_bonus"`
}

type WorkLog struct {
	gorm.Model
	UserID  uint   `json:"user_id"`
	User    *User  `json:"user,omitempty" gorm:"foreignKey:UserID"`
	Date    string `json:"date" gorm:"not null;index"`
	Content string `json:"content" gorm:"type:text"`
}

type CoinTransaction struct {
	gorm.Model
	UserID      uint   `json:"user_id"`
	User        *User  `json:"user,omitempty"`
	TaskID      *uint  `json:"task_id"`
	Task        *Task  `json:"task,omitempty"`
	Amount      int    `json:"amount"`
	Type        string `json:"type"`
	Description string `json:"description"`
}

type CoinConfig struct {
	gorm.Model
	BaseCoinsPerTask     int     `json:"base_coins_per_task" gorm:"default:10"`
	EarlyCompletionBonus int     `json:"early_completion_bonus" gorm:"default:5"`
	LateDeductionPerDay  int     `json:"late_deduction_per_day" gorm:"default:2"`
	UrgentTaskMultiplier int     `json:"urgent_task_multiplier" gorm:"default:3"`
	HighTaskMultiplier   int     `json:"high_task_multiplier" gorm:"default:2"`
	MediumTaskMultiplier int     `json:"medium_task_multiplier" gorm:"default:1"`
	MaxDeductionPercent  int     `json:"max_deduction_percent" gorm:"default:50"`
	OfficeWifi           string  `json:"office_wifi"`
	OfficeLat            float64 `json:"office_lat" gorm:"default:0"`
	OfficeLng            float64 `json:"office_lng" gorm:"default:0"`
	OfficeRadius         float64 `json:"office_radius" gorm:"default:100"`
}

type LeaderboardEntry struct {
	UserID     uint    `json:"user_id"`
	Name       string  `json:"name"`
	Department string  `json:"department"`
	TotalCoins int     `json:"total_coins"`
	TasksDone  int     `json:"tasks_done"`
	OnTime     int     `json:"on_time"`
	Late       int     `json:"late"`
	Rank       int     `json:"rank"`
	OnTimeRate float64 `json:"on_time_rate"`
}

type Activity struct {
	gorm.Model
	Type        string `json:"type"` // info, success, warning, error
	Title       string `json:"title"`
	Description string `json:"description"`
	UserID      *uint  `json:"user_id"`
	User        *User  `json:"user,omitempty"`
}

func LogActivity(db *gorm.DB, aType, title, desc string, userID *uint) {
	db.Create(&Activity{
		Type:        aType,
		Title:       title,
		Description: desc,
		UserID:      userID,
	})
}

type Attendance struct {
	gorm.Model
	UserID       uint       `json:"user_id"`
	User         *User      `json:"user,omitempty" gorm:"foreignKey:UserID"`
	Date         string     `json:"date" gorm:"not null;index"`
	CheckInAt    *time.Time `json:"check_in_at"`
	CheckOutAt   *time.Time `json:"check_out_at"`
	CheckInWifi  string     `json:"check_in_wifi"`
	CheckInLat   float64    `json:"check_in_lat"`
	CheckInLng   float64    `json:"check_in_lng"`
	CheckOutWifi string     `json:"check_out_wifi"`
	CheckOutLat  float64    `json:"check_out_lat"`
	CheckOutLng  float64    `json:"check_out_lng"`
}

type MonthlyPerformance struct {
	Month       string  `json:"month"`
	TasksDone   int64   `json:"tasks_done"`
	OnTime      int64   `json:"on_time"`
	Late        int64   `json:"late"`
	CoinsEarned int64   `json:"coins_earned"`
	OnTimeRate  float64 `json:"on_time_rate"`
}
