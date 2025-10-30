;; routing-and-ux.clar
;; Smart contract for multimodal routing, accessibility features, and emissions scoring

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-input (err u202))
(define-constant err-route-not-available (err u203))

;; Transport mode constants
(define-constant mode-walking u1)
(define-constant mode-cycling u2)
(define-constant mode-bus u3)
(define-constant mode-metro u4)
(define-constant mode-car u5)
(define-constant mode-scooter u6)

;; Data Variables
(define-data-var route-count uint u0)
(define-data-var accessibility-request-count uint u0)
(define-data-var emissions-calculation-count uint u0)

;; Data Maps

;; Route storage
(define-map routes
  { route-id: uint }
  {
    origin: (string-ascii 100),
    destination: (string-ascii 100),
    mode: uint,
    distance: uint,
    duration: uint,
    cost: uint,
    created-at: uint,
    requested-by: principal
  }
)

;; Multimodal route segments
(define-map route-segments
  { route-id: uint, segment-index: uint }
  {
    mode: uint,
    start-point: (string-ascii 100),
    end-point: (string-ascii 100),
    distance: uint,
    duration: uint,
    transfer-time: uint
  }
)

;; Accessibility profiles
(define-map accessibility-profiles
  { user: principal }
  {
    wheelchair-accessible: bool,
    hearing-impaired: bool,
    visual-impaired: bool,
    mobility-aid: bool,
    preferred-modes: (list 5 uint)
  }
)

;; Accessibility-friendly routes
(define-map accessible-routes
  { route-id: uint }
  {
    wheelchair-accessible: bool,
    elevator-count: uint,
    ramp-count: uint,
    audio-announcements: bool,
    visual-signage: bool,
    accessibility-score: uint
  }
)

;; Emissions data per mode
(define-map transport-emissions
  { mode: uint }
  {
    co2-per-km: uint,
    particulate-matter: uint,
    energy-efficiency: uint
  }
)

;; Route emissions calculations
(define-map route-emissions
  { route-id: uint }
  {
    total-co2: uint,
    total-pm: uint,
    efficiency-score: uint,
    calculated-at: uint
  }
)

;; User route preferences
(define-map user-preferences
  { user: principal }
  {
    prefer-eco-friendly: bool,
    max-walking-distance: uint,
    avoid-transfers: bool,
    preferred-departure: uint
  }
)

;; Read-only functions

(define-read-only (get-route (route-id uint))
  (ok (map-get? routes { route-id: route-id }))
)

(define-read-only (get-route-segment (route-id uint) (segment-index uint))
  (ok (map-get? route-segments { route-id: route-id, segment-index: segment-index }))
)

(define-read-only (get-accessibility-profile (user principal))
  (ok (map-get? accessibility-profiles { user: user }))
)

(define-read-only (get-accessible-route (route-id uint))
  (ok (map-get? accessible-routes { route-id: route-id }))
)

(define-read-only (get-transport-emissions (mode uint))
  (ok (map-get? transport-emissions { mode: mode }))
)

(define-read-only (get-route-emissions (route-id uint))
  (ok (map-get? route-emissions { route-id: route-id }))
)

(define-read-only (get-user-preferences (user principal))
  (ok (map-get? user-preferences { user: user }))
)

(define-read-only (get-route-count)
  (ok (var-get route-count))
)

;; Public functions

;; Create a simple route
(define-public (create-route
  (origin (string-ascii 100))
  (destination (string-ascii 100))
  (mode uint)
  (distance uint)
  (duration uint)
  (cost uint)
  (timestamp uint))
  (let
    (
      (new-route-id (+ (var-get route-count) u1))
    )
    (asserts! (and (>= mode u1) (<= mode u6)) err-invalid-input)
    (asserts! (> distance u0) err-invalid-input)
    (asserts! (> duration u0) err-invalid-input)
    (map-set routes
      { route-id: new-route-id }
      {
        origin: origin,
        destination: destination,
        mode: mode,
        distance: distance,
        duration: duration,
        cost: cost,
        created-at: timestamp,
        requested-by: tx-sender
      }
    )
    (var-set route-count new-route-id)
    (ok new-route-id)
  )
)

;; Add segment to multimodal route
(define-public (add-route-segment
  (route-id uint)
  (segment-index uint)
  (mode uint)
  (start-point (string-ascii 100))
  (end-point (string-ascii 100))
  (distance uint)
  (duration uint)
  (transfer-time uint))
  (let
    (
      (route (unwrap! (map-get? routes { route-id: route-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get requested-by route)) err-owner-only)
    (asserts! (and (>= mode u1) (<= mode u6)) err-invalid-input)
    (map-set route-segments
      { route-id: route-id, segment-index: segment-index }
      {
        mode: mode,
        start-point: start-point,
        end-point: end-point,
        distance: distance,
        duration: duration,
        transfer-time: transfer-time
      }
    )
    (ok true)
  )
)

;; Set user accessibility profile
(define-public (set-accessibility-profile
  (wheelchair-accessible bool)
  (hearing-impaired bool)
  (visual-impaired bool)
  (mobility-aid bool)
  (preferred-modes (list 5 uint)))
  (begin
    (map-set accessibility-profiles
      { user: tx-sender }
      {
        wheelchair-accessible: wheelchair-accessible,
        hearing-impaired: hearing-impaired,
        visual-impaired: visual-impaired,
        mobility-aid: mobility-aid,
        preferred-modes: preferred-modes
      }
    )
    (var-set accessibility-request-count (+ (var-get accessibility-request-count) u1))
    (ok true)
  )
)

;; Mark route as accessible
(define-public (mark-route-accessible
  (route-id uint)
  (wheelchair-accessible bool)
  (elevator-count uint)
  (ramp-count uint)
  (audio-announcements bool)
  (visual-signage bool)
  (accessibility-score uint))
  (begin
    (asserts! (is-some (map-get? routes { route-id: route-id })) err-not-found)
    (asserts! (and (>= accessibility-score u0) (<= accessibility-score u100)) err-invalid-input)
    (map-set accessible-routes
      { route-id: route-id }
      {
        wheelchair-accessible: wheelchair-accessible,
        elevator-count: elevator-count,
        ramp-count: ramp-count,
        audio-announcements: audio-announcements,
        visual-signage: visual-signage,
        accessibility-score: accessibility-score
      }
    )
    (ok true)
  )
)

;; Set emissions data for transport mode
(define-public (set-transport-emissions
  (mode uint)
  (co2-per-km uint)
  (particulate-matter uint)
  (energy-efficiency uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (>= mode u1) (<= mode u6)) err-invalid-input)
    (map-set transport-emissions
      { mode: mode }
      {
        co2-per-km: co2-per-km,
        particulate-matter: particulate-matter,
        energy-efficiency: energy-efficiency
      }
    )
    (ok true)
  )
)

;; Calculate route emissions
(define-public (calculate-route-emissions
  (route-id uint)
  (timestamp uint))
  (let
    (
      (route (unwrap! (map-get? routes { route-id: route-id }) err-not-found))
      (emissions (unwrap! (map-get? transport-emissions { mode: (get mode route) }) err-not-found))
      (total-co2 (* (get co2-per-km emissions) (get distance route)))
      (total-pm (* (get particulate-matter emissions) (get distance route)))
      (efficiency (get energy-efficiency emissions))
    )
    (map-set route-emissions
      { route-id: route-id }
      {
        total-co2: total-co2,
        total-pm: total-pm,
        efficiency-score: efficiency,
        calculated-at: timestamp
      }
    )
    (var-set emissions-calculation-count (+ (var-get emissions-calculation-count) u1))
    (ok total-co2)
  )
)

;; Set user routing preferences
(define-public (set-user-preferences
  (prefer-eco-friendly bool)
  (max-walking-distance uint)
  (avoid-transfers bool)
  (preferred-departure uint))
  (begin
    (map-set user-preferences
      { user: tx-sender }
      {
        prefer-eco-friendly: prefer-eco-friendly,
        max-walking-distance: max-walking-distance,
        avoid-transfers: avoid-transfers,
        preferred-departure: preferred-departure
      }
    )
    (ok true)
  )
)

;; Compare emissions between two routes
(define-read-only (compare-route-emissions (route-id-1 uint) (route-id-2 uint))
  (let
    (
      (emissions-1 (unwrap! (map-get? route-emissions { route-id: route-id-1 }) err-not-found))
      (emissions-2 (unwrap! (map-get? route-emissions { route-id: route-id-2 }) err-not-found))
      (co2-diff (if (> (get total-co2 emissions-1) (get total-co2 emissions-2))
                    (- (get total-co2 emissions-1) (get total-co2 emissions-2))
                    (- (get total-co2 emissions-2) (get total-co2 emissions-1))))
    )
    (ok co2-diff)
  )
)

;; Get route with best accessibility score
(define-read-only (get-best-accessible-route (route-id-1 uint) (route-id-2 uint))
  (let
    (
      (accessible-1 (unwrap! (map-get? accessible-routes { route-id: route-id-1 }) err-not-found))
      (accessible-2 (unwrap! (map-get? accessible-routes { route-id: route-id-2 }) err-not-found))
    )
    (if (> (get accessibility-score accessible-1) (get accessibility-score accessible-2))
      (ok route-id-1)
      (ok route-id-2)
    )
  )
)

;; Calculate total multimodal route duration
(define-read-only (calculate-multimodal-duration (route-id uint) (segment-count uint))
  (let
    (
      (route (unwrap! (map-get? routes { route-id: route-id }) err-not-found))
    )
    (ok (get duration route))
  )
)

;; Admin: Delete route
(define-public (delete-route (route-id uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-some (map-get? routes { route-id: route-id })) err-not-found)
    (ok (map-delete routes { route-id: route-id }))
  )
)

;; title: routing-and-ux
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

