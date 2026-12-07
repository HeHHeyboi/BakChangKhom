package main

import (
	"errors"
	"fmt"
	"os"
	"strings"
)

// GetEnvVar อ่านค่าจากไฟล์ .env ก่อน ถ้าไม่มี (หรือไม่มีไฟล์) ค่อย fallback ไป os.Getenv
// เพราะโฮสต์จริง (Render / Railway / Fly.io) ใส่ค่าเป็น env var ไม่มีไฟล์ .env
func GetEnvVar(varName string) string {
	if value, ok := readDotEnv(varName); ok {
		return value
	}
	return os.Getenv(varName)
}

// readDotEnv หาค่าของ varName ใน .env · ok = false เมื่อไม่มีไฟล์ / ไม่เจอชื่อ / ค่าว่าง
func readDotEnv(varName string) (string, bool) {
	raw_data, err := os.ReadFile(".env")
	if errors.Is(err, os.ErrNotExist) {
		return "", false
	} else if err != nil {
		fmt.Println("Error: ", err)
		os.Exit(1)
	}

	// ไฟล์ที่สร้างบน Windows ลงท้ายบรรทัดด้วย \r\n → TrimSpace ตัด \r ทิ้ง ไม่งั้นค่าที่ได้จะมี \r ติดท้าย
	for cur_line, line := range strings.Split(string(raw_data), "\n") {
		line = strings.TrimSpace(line)
		if line == "" || strings.HasPrefix(line, "#") {
			continue
		}
		name, value, ok := strings.Cut(line, "=")
		if !ok {
			fmt.Printf("Invalid format can't find '=' at line %d\n", cur_line+1)
			continue
		}
		value = strings.TrimSpace(value)
		if value == "" {
			continue
		}
		if strings.TrimSpace(name) == varName {
			return value, true
		}
	}
	return "", false
}
