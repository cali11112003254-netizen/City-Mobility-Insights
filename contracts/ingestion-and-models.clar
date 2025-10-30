;; ingestion-and-models.clar
;; Smart contract for ingesting sensor data, GTFS feeds, congestion models, and event impact analysis

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-data (err u102))
(define-constant err-already-exists (err u103))

;; Data Variables
(define-data-var sensor-count uint u0)
(define-data-var gtfs-feed-count uint u0)
(define-data-var model-count uint u0)
(define-data-var event-count uint u0)

;; Data Maps

;; Sensor data storage
(define-map sensor-data
  { sensor-id: uint }
  {
    location: (string-ascii 100),
    traffic-count: uint,
    speed-avg: uint,
    timestamp: uint,
    status: (string-ascii 20),
    data-provider: principal
  }
)

;; GTFS feed data
(define-map gtfs-feeds
  { feed-id: uint }
  {
    agency-name: (string-ascii 100),
    route-id: (string-ascii 50),
    trip-count: uint,
    service-date: uint,
    status: (string-ascii 20),
    uploaded-by: principal
  }
)

;; Congestion models
(define-map congestion-models
  { model-id: uint }
  {
    model-name: (string-ascii 100),
    algorithm: (string-ascii 50),
    accuracy: uint,
    last-updated: uint,
    zone: (string-ascii 50),
    created-by: principal
  }
)

;; Event impact tracking
(define-map event-impacts
  { event-id: uint }
  {
    event-name: (string-ascii 100),
    event-type: (string-ascii 50),
    location: (string-ascii 100),
    impact-score: uint,
    start-time: uint,
    end-time: uint,
    recorded-by: principal
  }
)

;; Model predictions
(define-map model-predictions
  { prediction-id: uint }
  {
    model-id: uint,
    zone: (string-ascii 50),
    predicted-congestion: uint,
    confidence: uint,
    timestamp: uint
  }
)

;; Read-only functions

(define-read-only (get-sensor-data (sensor-id uint))
  (ok (map-get? sensor-data { sensor-id: sensor-id }))
)

(define-read-only (get-gtfs-feed (feed-id uint))
  (ok (map-get? gtfs-feeds { feed-id: feed-id }))
)

(define-read-only (get-congestion-model (model-id uint))
  (ok (map-get? congestion-models { model-id: model-id }))
)

(define-read-only (get-event-impact (event-id uint))
  (ok (map-get? event-impacts { event-id: event-id }))
)

(define-read-only (get-model-prediction (prediction-id uint))
  (ok (map-get? model-predictions { prediction-id: prediction-id }))
)

(define-read-only (get-sensor-count)
  (ok (var-get sensor-count))
)

(define-read-only (get-gtfs-feed-count)
  (ok (var-get gtfs-feed-count))
)

(define-read-only (get-model-count)
  (ok (var-get model-count))
)

(define-read-only (get-event-count)
  (ok (var-get event-count))
)

;; Public functions

;; Store sensor data
(define-public (store-sensor-data
  (location (string-ascii 100))
  (traffic-count uint)
  (speed-avg uint)
  (timestamp uint)
  (status (string-ascii 20)))
  (let
    (
      (new-sensor-id (+ (var-get sensor-count) u1))
    )
    (asserts! (> traffic-count u0) err-invalid-data)
    (asserts! (> speed-avg u0) err-invalid-data)
    (map-set sensor-data
      { sensor-id: new-sensor-id }
      {
        location: location,
        traffic-count: traffic-count,
        speed-avg: speed-avg,
        timestamp: timestamp,
        status: status,
        data-provider: tx-sender
      }
    )
    (var-set sensor-count new-sensor-id)
    (ok new-sensor-id)
  )
)

;; Update sensor data
(define-public (update-sensor-data
  (sensor-id uint)
  (traffic-count uint)
  (speed-avg uint)
  (timestamp uint)
  (status (string-ascii 20)))
  (let
    (
      (sensor (unwrap! (map-get? sensor-data { sensor-id: sensor-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get data-provider sensor)) err-owner-only)
    (map-set sensor-data
      { sensor-id: sensor-id }
      (merge sensor {
        traffic-count: traffic-count,
        speed-avg: speed-avg,
        timestamp: timestamp,
        status: status
      })
    )
    (ok true)
  )
)

;; Store GTFS feed
(define-public (store-gtfs-feed
  (agency-name (string-ascii 100))
  (route-id (string-ascii 50))
  (trip-count uint)
  (service-date uint)
  (status (string-ascii 20)))
  (let
    (
      (new-feed-id (+ (var-get gtfs-feed-count) u1))
    )
    (asserts! (> trip-count u0) err-invalid-data)
    (map-set gtfs-feeds
      { feed-id: new-feed-id }
      {
        agency-name: agency-name,
        route-id: route-id,
        trip-count: trip-count,
        service-date: service-date,
        status: status,
        uploaded-by: tx-sender
      }
    )
    (var-set gtfs-feed-count new-feed-id)
    (ok new-feed-id)
  )
)

;; Create congestion model
(define-public (create-congestion-model
  (model-name (string-ascii 100))
  (algorithm (string-ascii 50))
  (accuracy uint)
  (zone (string-ascii 50))
  (timestamp uint))
  (let
    (
      (new-model-id (+ (var-get model-count) u1))
    )
    (asserts! (and (>= accuracy u0) (<= accuracy u100)) err-invalid-data)
    (map-set congestion-models
      { model-id: new-model-id }
      {
        model-name: model-name,
        algorithm: algorithm,
        accuracy: accuracy,
        last-updated: timestamp,
        zone: zone,
        created-by: tx-sender
      }
    )
    (var-set model-count new-model-id)
    (ok new-model-id)
  )
)

;; Update congestion model
(define-public (update-congestion-model
  (model-id uint)
  (accuracy uint)
  (timestamp uint))
  (let
    (
      (model (unwrap! (map-get? congestion-models { model-id: model-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get created-by model)) err-owner-only)
    (asserts! (and (>= accuracy u0) (<= accuracy u100)) err-invalid-data)
    (map-set congestion-models
      { model-id: model-id }
      (merge model {
        accuracy: accuracy,
        last-updated: timestamp
      })
    )
    (ok true)
  )
)

;; Record event impact
(define-public (record-event-impact
  (event-name (string-ascii 100))
  (event-type (string-ascii 50))
  (location (string-ascii 100))
  (impact-score uint)
  (start-time uint)
  (end-time uint))
  (let
    (
      (new-event-id (+ (var-get event-count) u1))
    )
    (asserts! (and (>= impact-score u0) (<= impact-score u100)) err-invalid-data)
    (asserts! (< start-time end-time) err-invalid-data)
    (map-set event-impacts
      { event-id: new-event-id }
      {
        event-name: event-name,
        event-type: event-type,
        location: location,
        impact-score: impact-score,
        start-time: start-time,
        end-time: end-time,
        recorded-by: tx-sender
      }
    )
    (var-set event-count new-event-id)
    (ok new-event-id)
  )
)

;; Store model prediction
(define-public (store-prediction
  (model-id uint)
  (zone (string-ascii 50))
  (predicted-congestion uint)
  (confidence uint)
  (timestamp uint))
  (let
    (
      (prediction-id (+ (var-get sensor-count) (var-get model-count)))
    )
    (asserts! (is-some (map-get? congestion-models { model-id: model-id })) err-not-found)
    (asserts! (and (>= confidence u0) (<= confidence u100)) err-invalid-data)
    (asserts! (and (>= predicted-congestion u0) (<= predicted-congestion u100)) err-invalid-data)
    (map-set model-predictions
      { prediction-id: prediction-id }
      {
        model-id: model-id,
        zone: zone,
        predicted-congestion: predicted-congestion,
        confidence: confidence,
        timestamp: timestamp
      }
    )
    (ok prediction-id)
  )
)

;; Admin function to delete sensor data
(define-public (delete-sensor-data (sensor-id uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-some (map-get? sensor-data { sensor-id: sensor-id })) err-not-found)
    (ok (map-delete sensor-data { sensor-id: sensor-id }))
  )
)

;; Get traffic statistics for a zone (simple aggregation)
(define-read-only (calculate-zone-traffic-avg (sensor-id-1 uint) (sensor-id-2 uint))
  (let
    (
      (sensor-1 (unwrap! (map-get? sensor-data { sensor-id: sensor-id-1 }) err-not-found))
      (sensor-2 (unwrap! (map-get? sensor-data { sensor-id: sensor-id-2 }) err-not-found))
      (avg-traffic (/ (+ (get traffic-count sensor-1) (get traffic-count sensor-2)) u2))
    )
    (ok avg-traffic)
  )
)

;; title: ingestion-and-models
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

