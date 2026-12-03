package crud

// SaveInfo โครงสร้าง JSON ของเซฟเกม ตรงกับ SaveGame.save() ใน Scripts/Core/save_game.gd (VERSION 11)
// ฟิลด์ที่โครงสร้างไม่ตายตัว (Dictionary ที่คีย์เปลี่ยนตามเนื้อหาเกม) ใช้ map[string]any
type SaveInfo struct {
	Version   int           `json:"version"`
	SavedAt   string        `json:"saved_at"`
	Game      SaveGameState `json:"game"`
	Time      SaveTime      `json:"time"`
	Loop      SaveLoop      `json:"loop"`
	Quest     SaveQuest     `json:"quest"`
	Inventory SaveInventory `json:"inventory"`
	Location  int           `json:"location"` // SceneRouter id
}

// SaveGameState = "game" · ค่าจาก GameState
type SaveGameState struct {
	Money        int               `json:"money"`
	XP           int               `json:"xp"`
	Reputation   int               `json:"reputation"`
	Satisfaction []int             `json:"satisfaction"`
	PartClears   map[string]int    `json:"part_clears"`
	StoryFlags   map[string]any    `json:"story_flags"`
	LevelStars   map[string]int    `json:"level_stars"`
	Debt         int               `json:"debt"`
	VillageFund  int               `json:"village_fund"`
	Ending       string            `json:"ending"`
	MonthResults []map[string]any  `json:"month_results"`
	MissedMonths int               `json:"missed_months"`
	DebtStreak   int               `json:"debt_streak"`
	ShopClosed   bool              `json:"shop_closed"`
	HelpMode     bool              `json:"help_mode"`
	Ledger       []SaveLedgerEntry `json:"ledger"`
	NPC          SaveNPC           `json:"npc"`
	RankLevel    int               `json:"rank_level"`
	LearnLog     []map[string]any  `json:"learn_log"`
	ScenarioLog  []map[string]any  `json:"scenario_log"`
	RequestLog   []map[string]any  `json:"request_log"`
	GroupFair    int               `json:"group_fair"`
	RunSeed      int64             `json:"run_seed"`
	EventState   map[string]any    `json:"event_state"`
	EventLog     []map[string]any  `json:"event_log"`
	SellerBlack  map[string]any    `json:"seller_blacklist"`
	Achievements map[string]any    `json:"achievements"`
	AchStats     map[string]any    `json:"ach_stats"`
	AchPinned    []string          `json:"ach_pinned"`
	GiftsRecv    map[string]any    `json:"gifts_received"`
	PlaytimeSec  int               `json:"playtime_sec"`
	City         map[string]any    `json:"city"` // GameState.CITY_DEFAULT
	ExamAttempts map[string]int    `json:"exam_attempts"`
	ExamDay      int               `json:"exam_day"`
	Perks        map[string]string `json:"perks"`
	ThreeStars   map[string]int    `json:"three_stars"`
}

// SaveLedgerEntry = สมุดบัญชีร้าน 1 รายการ
type SaveLedgerEntry struct {
	Ch     int    `json:"ch"`
	Day    int    `json:"day"`
	Kind   string `json:"kind"`
	Amount int    `json:"amount"`
	Note   string `json:"note"`
}

// SaveNPC = ลูกค้าประจำ (ความสนิท · ประวัติเครื่อง · มาร้านล่าสุด · เรื่องที่ฟังแล้ว)
type SaveNPC struct {
	Affinity  map[string]int             `json:"affinity"`
	History   map[string][]SaveNPCRecord `json:"history"`
	LastVisit map[string]int             `json:"last_visit"`
	Stories   map[string][]int           `json:"stories"`
	Log       []SaveAffinityLog          `json:"log"`
}

type SaveNPCRecord struct {
	Ch   int    `json:"ch"`
	Day  int    `json:"day"`
	Text string `json:"text"`
}

type SaveAffinityLog struct {
	Ch    int    `json:"ch"`
	ID    string `json:"id"`
	Delta int    `json:"delta"`
}

// SaveTime = "time" · กะ + ชั่วโมงงานสะสมของเดือน
type SaveTime struct {
	Shift  int `json:"shift"`
	Worked int `json:"worked"`
}

// SaveLoop = "loop" · สถานะ DayLoop
type SaveLoop struct {
	Door            []SaveDoorEntry     `json:"door"`
	Appointments    []SaveAppointment   `json:"appointments"`
	AcceptedToday   int                 `json:"accepted_today"`
	HelperUsed      int                 `json:"helper_used"`
	Shelf           map[string]any      `json:"shelf"` // RepairShelf.to_save()
	Vendor          map[string]any      `json:"vendor"`
	OTThisWeek      int                 `json:"ot_this_week"`
	PartsSeen       []string            `json:"parts_seen"`
	BreakDone       bool                `json:"break_done"`
	DemoOver        bool                `json:"demo_over"`
	DemoAck         bool                `json:"demo_ack"`
	WeekStartMoney  int                 `json:"week_start_money"`
	ForceActive     bool                `json:"force_active"`
	PendingSummary  int                 `json:"pending_summary"`
	SummaryMonthEnd bool                `json:"summary_month_end"`
	LastBill        map[string]any      `json:"last_bill"`
	Waves           []SaveWave          `json:"waves"`
	VisitorsToday   int                 `json:"visitors_today"`
	VisitorsArrived int                 `json:"visitors_arrived"`
	Recent          []string            `json:"recent"` // resource_path ของงานที่เพิ่งออก
	ScenarioRecent  map[string][]string `json:"scenario_recent"`
	RecentRequests  []string            `json:"recent_requests"`
	EventsToday     []string            `json:"events_today"`
	EventCards      []SaveEventCard     `json:"event_cards"`
	Outage          []int               `json:"outage"` // [x, y] · [-1, -1] = ไม่มีไฟดับ
	Booth           bool                `json:"booth"`
	Contract        bool                `json:"contract"`
	FakeSale        bool                `json:"fake_sale"`
	Deals           []map[string]any    `json:"deals"`
}

// SaveDoorEntry = คนยืนหน้าประตู · Case คือ String path หรือ Dictionary { path, npc, device, ... } (CustomerCase.to_ref)
type SaveDoorEntry struct {
	Case      any         `json:"case"`
	Phone     bool        `json:"phone"`
	Appointed bool        `json:"appointed"`
	Free      bool        `json:"free"`
	Waited    int         `json:"waited"`
	Pickup    *SavePickup `json:"pickup,omitempty"` // ลูกค้ามารับเครื่อง
}

type SavePickup struct {
	Order    map[string]any `json:"order"` // RepairShelf.Order.to_dict()
	Late     int            `json:"late"`
	Mult     float64        `json:"mult"`
	SatDelta int            `json:"sat_delta"`
	OnTime   bool           `json:"on_time"`
}

type SaveAppointment struct {
	Case any  `json:"case"`
	Free bool `json:"free"`
}

type SaveWave struct {
	Minute int `json:"minute"`
	Count  int `json:"count"`
}

type SaveEventCard struct {
	ID     string `json:"id"`
	Minute int    `json:"minute"`
}

// SaveQuest = "quest" · ขั้นเควสต์หลัก
type SaveQuest struct {
	Task int  `json:"task"`
	Done bool `json:"done"`
}

// SaveInventory = "inventory" · คลังของ + ของที่สั่งออนไลน์
type SaveInventory struct {
	Slots      int                `json:"slots"`
	ShelfSlots int                `json:"shelf_slots"`
	Items      []SaveItem         `json:"items"`
	Bought     map[string]int     `json:"bought"`
	Week       int                `json:"week"`
	Upgrades   []string           `json:"upgrades"`
	Pending    []SavePendingOrder `json:"pending"`
}

type SaveItem struct {
	ID          string `json:"id"`
	Path        string `json:"path"`
	Qty         int    `json:"qty"`
	Condition   string `json:"condition"`
	ReservedFor string `json:"reserved_for"`
	Cost        int    `json:"cost"`
}

type SavePendingOrder struct {
	ID     string `json:"id"`
	Path   string `json:"path"`
	Qty    int    `json:"qty"`
	Cost   int    `json:"cost"`
	Slots  int    `json:"slots"`
	Arrive int    `json:"arrive"`
}
