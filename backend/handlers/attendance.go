package handlers

import (
	"math"
	"net/http"
	"taskmanager/database"
	"taskmanager/models"
	"time"

	"github.com/gin-gonic/gin"
)

const (
	officeWifi1 = "Jayashri wifi"
	officeWifi2 = "Jayashri_5g"
	officeLat   = 19.084013760155088
	officeLng   = 73.0152449606404
	maxRadiusM  = 100.0
)

func haversine(lat1, lng1, lat2, lng2 float64) float64 {
	const R = 6371000
	φ1 := lat1 * math.Pi / 180
	φ2 := lat2 * math.Pi / 180
	Δφ := (lat2 - lat1) * math.Pi / 180
	Δλ := (lng2 - lng1) * math.Pi / 180
	a := math.Sin(Δφ/2)*math.Sin(Δφ/2) +
		math.Cos(φ1)*math.Cos(φ2)*math.Sin(Δλ/2)*math.Sin(Δλ/2)
	return R * 2 * math.Atan2(math.Sqrt(a), math.Sqrt(1-a))
}

func isAtOffice(ssid string, lat, lng float64) bool {
	wifiOK := ssid == officeWifi1 || ssid == officeWifi2
	gpsOK := lat != 0 && lng != 0 && haversine(lat, lng, officeLat, officeLng) <= maxRadiusM
	return wifiOK || gpsOK
}

type attendanceLocationReq struct {
	WifiSSID  string  `json:"wifi_ssid"`
	Latitude  float64 `json:"latitude"`
	Longitude float64 `json:"longitude"`
}

func CheckIn(c *gin.Context) {
	userID := c.MustGet("userID").(uint)
	date := time.Now().Format("2006-01-02")

	var existing models.Attendance
	if err := database.DB.Where("user_id = ? AND date = ?", userID, date).First(&existing).Error; err == nil {
		c.JSON(http.StatusConflict, gin.H{"error": "Already checked in today"})
		return
	}

	var req attendanceLocationReq
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid request body"})
		return
	}

	if !isAtOffice(req.WifiSSID, req.Latitude, req.Longitude) {
		c.JSON(http.StatusForbidden, gin.H{"error": "Check-in allowed only from office WiFi or office location"})
		return
	}

	now := time.Now()
	att := models.Attendance{
		UserID:      userID,
		Date:        date,
		CheckInAt:   &now,
		CheckInWifi: req.WifiSSID,
		CheckInLat:  req.Latitude,
		CheckInLng:  req.Longitude,
	}
	database.DB.Create(&att)
	c.JSON(http.StatusOK, att)
}

func CheckOut(c *gin.Context) {
	userID := c.MustGet("userID").(uint)
	date := time.Now().Format("2006-01-02")

	var att models.Attendance
	if err := database.DB.Where("user_id = ? AND date = ?", userID, date).First(&att).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "No check-in found for today"})
		return
	}
	if att.CheckOutAt != nil {
		c.JSON(http.StatusConflict, gin.H{"error": "Already checked out today"})
		return
	}

	var req attendanceLocationReq
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid request body"})
		return
	}

	if !isAtOffice(req.WifiSSID, req.Latitude, req.Longitude) {
		c.JSON(http.StatusForbidden, gin.H{"error": "Check-out allowed only from office WiFi or office location"})
		return
	}

	now := time.Now()
	database.DB.Model(&att).Updates(map[string]interface{}{
		"check_out_at":   now,
		"check_out_wifi": req.WifiSSID,
		"check_out_lat":  req.Latitude,
		"check_out_lng":  req.Longitude,
	})
	att.CheckOutAt = &now
	att.CheckOutWifi = req.WifiSSID
	att.CheckOutLat = req.Latitude
	att.CheckOutLng = req.Longitude
	c.JSON(http.StatusOK, att)
}

func GetTodayAttendance(c *gin.Context) {
	userID := c.MustGet("userID").(uint)
	date := time.Now().Format("2006-01-02")

	var att models.Attendance
	if err := database.DB.Where("user_id = ? AND date = ?", userID, date).First(&att).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "No attendance record for today"})
		return
	}
	c.JSON(http.StatusOK, att)
}

func GetMyAttendance(c *gin.Context) {
	userID := c.MustGet("userID").(uint)

	var records []models.Attendance
	database.DB.Where("user_id = ?", userID).Order("date desc").Limit(30).Find(&records)
	c.JSON(http.StatusOK, records)
}

func GetAllAttendance(c *gin.Context) {
	date := c.Query("date")

	var records []models.Attendance
	q := database.DB.Preload("User").Order("date desc, check_in_at asc")
	if date != "" {
		q = q.Where("date = ?", date)
	}
	q.Limit(200).Find(&records)
	c.JSON(http.StatusOK, records)
}
