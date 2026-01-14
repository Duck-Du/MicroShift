;; title: MicroShift
;; version: 1.0.0
;; summary: Micromobility protocol for tokenizing last-mile transportation
;; description: A decentralized protocol for e-scooter adoption, shared mobility
;;              infrastructure growth, and last-mile transportation trends

;; traits
;;

;; token definitions
(define-fungible-token SHIFT)

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-AUTHORIZED (err u101))
(define-constant ERR-INSUFFICIENT-BALANCE (err u102))
(define-constant ERR-VEHICLE-NOT-FOUND (err u103))
(define-constant ERR-VEHICLE-IN-USE (err u104))
(define-constant ERR-VEHICLE-NOT-IN-USE (err u105))
(define-constant ERR-INVALID-AMOUNT (err u106))
(define-constant ERR-ZONE-NOT-FOUND (err u107))
(define-constant ERR-VEHICLE-EXISTS (err u108))
(define-constant ERR-INVALID-VEHICLE-TYPE (err u109))
(define-constant ERR-INVALID-ZONE (err u110))

;; Vehicle types
(define-constant VEHICLE-TYPE-SCOOTER u1)
(define-constant VEHICLE-TYPE-EBIKE u2)
(define-constant VEHICLE-TYPE-ESKATE u3)

;; Ride pricing (in micro-tokens per minute)
(define-constant BASE-RATE-PER-MINUTE u10)
(define-constant UNLOCK-FEE u50)

;; Reward constants
(define-constant REWARD-PER-RIDE u5)
(define-constant INFRASTRUCTURE-REWARD u100)

;; data vars
(define-data-var total-vehicles uint u0)
(define-data-var total-rides uint u0)
(define-data-var total-zones uint u0)
(define-data-var protocol-paused bool false)
(define-data-var treasury-balance uint u0)

;; data maps

;; Vehicle registry
(define-map vehicles
  { vehicle-id: uint }
  {
    vehicle-type: uint,
    owner: principal,
    is-available: bool,
    current-rider: (optional principal),
    ride-start-block: uint,
    total-rides: uint,
    total-earnings: uint,
    zone-id: uint,
    battery-level: uint
  }
)

;; Mobility zones (geographic areas for operations)
(define-map mobility-zones
  { zone-id: uint }
  {
    name: (string-ascii 50),
    is-active: bool,
    vehicle-count: uint,
    total-rides: uint,
    rate-multiplier: uint
  }
)

;; User profiles
(define-map user-profiles
  { user: principal }
  {
    total-rides: uint,
    total-spent: uint,
    rewards-earned: uint,
    is-operator: bool,
    reputation-score: uint
  }
)

;; Active rides tracking
(define-map active-rides
  { rider: principal }
  {
    vehicle-id: uint,
    start-block: uint,
    zone-id: uint
  }
)

;; Infrastructure contributions
(define-map infrastructure-contributions
  { contributor: principal }
  {
    total-contributed: uint,
    vehicles-added: uint,
    zones-created: uint
  }
)

;; Operator whitelist
(define-map operators
  { operator: principal }
  { is-active: bool }
)

;; public functions

;; Initialize protocol with initial token supply
(define-public (initialize (initial-supply uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
    (asserts! (> initial-supply u0) ERR-INVALID-AMOUNT)
    (try! (ft-mint? SHIFT initial-supply CONTRACT-OWNER))
    (ok true)
  )
)

;; Add a new operator
(define-public (add-operator (operator principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
    (map-set operators { operator: operator } { is-active: true })
    (ok true)
  )
)

;; Remove an operator
(define-public (remove-operator (operator principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
    (map-set operators { operator: operator } { is-active: false })
    (ok true)
  )
)

;; Create a new mobility zone
(define-public (create-zone (name (string-ascii 50)) (rate-multiplier uint))
  (let
    (
      (zone-id (+ (var-get total-zones) u1))
    )
    (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-operator tx-sender)) ERR-NOT-AUTHORIZED)
    (asserts! (> rate-multiplier u0) ERR-INVALID-ZONE)
    (map-set mobility-zones
      { zone-id: zone-id }
      {
        name: name,
        is-active: true,
        vehicle-count: u0,
        total-rides: u0,
        rate-multiplier: rate-multiplier
      }
    )
    (var-set total-zones zone-id)
    (update-contribution tx-sender u0 u0 u1)
    (ok zone-id)
  )
)

;; Register a new vehicle
(define-public (register-vehicle (vehicle-type uint) (zone-id uint))
  (let
    (
      (vehicle-id (+ (var-get total-vehicles) u1))
      (zone (unwrap! (map-get? mobility-zones { zone-id: zone-id }) ERR-ZONE-NOT-FOUND))
    )
    (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-operator tx-sender)) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-vehicle-type vehicle-type) ERR-INVALID-VEHICLE-TYPE)
    (asserts! (get is-active zone) ERR-ZONE-NOT-FOUND)

    (map-set vehicles
      { vehicle-id: vehicle-id }
      {
        vehicle-type: vehicle-type,
        owner: tx-sender,
        is-available: true,
        current-rider: none,
        ride-start-block: u0,
        total-rides: u0,
        total-earnings: u0,
        zone-id: zone-id,
        battery-level: u100
      }
    )

    ;; Update zone vehicle count
    (map-set mobility-zones
      { zone-id: zone-id }
      (merge zone { vehicle-count: (+ (get vehicle-count zone) u1) })
    )

    (var-set total-vehicles vehicle-id)
    (update-contribution tx-sender u0 u1 u0)
    (ok vehicle-id)
  )
)

;; Start a ride
(define-public (start-ride (vehicle-id uint))
  (let
    (
      (vehicle (unwrap! (map-get? vehicles { vehicle-id: vehicle-id }) ERR-VEHICLE-NOT-FOUND))
      (user-profile (default-to
        { total-rides: u0, total-spent: u0, rewards-earned: u0, is-operator: false, reputation-score: u50 }
        (map-get? user-profiles { user: tx-sender })
      ))
    )
    (asserts! (not (var-get protocol-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (get is-available vehicle) ERR-VEHICLE-IN-USE)
    (asserts! (is-none (map-get? active-rides { rider: tx-sender })) ERR-VEHICLE-IN-USE)
    (asserts! (> (get battery-level vehicle) u10) ERR-VEHICLE-NOT-FOUND)

    ;; Pay unlock fee
    (try! (ft-transfer? SHIFT UNLOCK-FEE tx-sender CONTRACT-OWNER))

    ;; Update vehicle status
    (map-set vehicles
      { vehicle-id: vehicle-id }
      (merge vehicle {
        is-available: false,
        current-rider: (some tx-sender),
        ride-start-block: stacks-block-height
      })
    )

    ;; Track active ride
    (map-set active-rides
      { rider: tx-sender }
      {
        vehicle-id: vehicle-id,
        start-block: stacks-block-height,
        zone-id: (get zone-id vehicle)
      }
    )

    (ok true)
  )
)

;; End a ride
(define-public (end-ride)
  (let
    (
      (ride (unwrap! (map-get? active-rides { rider: tx-sender }) ERR-VEHICLE-NOT-IN-USE))
      (vehicle-id (get vehicle-id ride))
      (vehicle (unwrap! (map-get? vehicles { vehicle-id: vehicle-id }) ERR-VEHICLE-NOT-FOUND))
      (zone (unwrap! (map-get? mobility-zones { zone-id: (get zone-id ride) }) ERR-ZONE-NOT-FOUND))
      (ride-duration (- stacks-block-height (get start-block ride)))
      (ride-cost (calculate-ride-cost ride-duration (get rate-multiplier zone)))
      (user-profile (default-to
        { total-rides: u0, total-spent: u0, rewards-earned: u0, is-operator: false, reputation-score: u50 }
        (map-get? user-profiles { user: tx-sender })
      ))
      (new-battery (if (> (get battery-level vehicle) ride-duration)
                      (- (get battery-level vehicle) ride-duration)
                      u0))
    )
    ;; Charge for the ride
    (try! (ft-transfer? SHIFT ride-cost tx-sender (get owner vehicle)))

    ;; Mint rewards for rider
    (try! (ft-mint? SHIFT REWARD-PER-RIDE tx-sender))

    ;; Update vehicle
    (map-set vehicles
      { vehicle-id: vehicle-id }
      (merge vehicle {
        is-available: true,
        current-rider: none,
        ride-start-block: u0,
        total-rides: (+ (get total-rides vehicle) u1),
        total-earnings: (+ (get total-earnings vehicle) ride-cost),
        battery-level: new-battery
      })
    )

    ;; Update zone stats
    (map-set mobility-zones
      { zone-id: (get zone-id ride) }
      (merge zone { total-rides: (+ (get total-rides zone) u1) })
    )

    ;; Update user profile
    (map-set user-profiles
      { user: tx-sender }
      {
        total-rides: (+ (get total-rides user-profile) u1),
        total-spent: (+ (get total-spent user-profile) (+ ride-cost UNLOCK-FEE)),
        rewards-earned: (+ (get rewards-earned user-profile) REWARD-PER-RIDE),
        is-operator: (get is-operator user-profile),
        reputation-score: (min u100 (+ (get reputation-score user-profile) u1))
      }
    )

    ;; Remove active ride
    (map-delete active-rides { rider: tx-sender })

    ;; Update global stats
    (var-set total-rides (+ (var-get total-rides) u1))

    (ok { ride-cost: ride-cost, duration: ride-duration, rewards: REWARD-PER-RIDE })
  )
)

;; Recharge vehicle battery (operators only)
(define-public (recharge-vehicle (vehicle-id uint))
  (let
    (
      (vehicle (unwrap! (map-get? vehicles { vehicle-id: vehicle-id }) ERR-VEHICLE-NOT-FOUND))
    )
    (asserts! (or (is-eq tx-sender CONTRACT-OWNER)
                  (is-eq tx-sender (get owner vehicle))
                  (is-operator tx-sender)) ERR-NOT-AUTHORIZED)
    (asserts! (get is-available vehicle) ERR-VEHICLE-IN-USE)

    ;; Reward for recharging
    (try! (ft-mint? SHIFT INFRASTRUCTURE-REWARD tx-sender))

    (map-set vehicles
      { vehicle-id: vehicle-id }
      (merge vehicle { battery-level: u100 })
    )

    (update-contribution tx-sender INFRASTRUCTURE-REWARD u0 u0)
    (ok true)
  )
)

;; Transfer tokens
(define-public (transfer (amount uint) (recipient principal))
  (begin
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (try! (ft-transfer? SHIFT amount tx-sender recipient))
    (ok true)
  )
)

;; Pause/unpause protocol (owner only)
(define-public (set-protocol-paused (paused bool))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
    (var-set protocol-paused paused)
    (ok true)
  )
)

;; Deactivate a zone
(define-public (deactivate-zone (zone-id uint))
  (let
    (
      (zone (unwrap! (map-get? mobility-zones { zone-id: zone-id }) ERR-ZONE-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
    (map-set mobility-zones
      { zone-id: zone-id }
      (merge zone { is-active: false })
    )
    (ok true)
  )
)

;; read only functions

;; Get token balance
(define-read-only (get-balance (account principal))
  (ok (ft-get-balance SHIFT account))
)

;; Get token name
(define-read-only (get-name)
  (ok "MicroShift Token")
)

;; Get token symbol
(define-read-only (get-symbol)
  (ok "SHIFT")
)

;; Get token decimals
(define-read-only (get-decimals)
  (ok u6)
)

;; Get total supply
(define-read-only (get-total-supply)
  (ok (ft-get-supply SHIFT))
)

;; Get vehicle details
(define-read-only (get-vehicle (vehicle-id uint))
  (map-get? vehicles { vehicle-id: vehicle-id })
)

;; Get zone details
(define-read-only (get-zone (zone-id uint))
  (map-get? mobility-zones { zone-id: zone-id })
)

;; Get user profile
(define-read-only (get-user-profile (user principal))
  (map-get? user-profiles { user: user })
)

;; Get active ride for a user
(define-read-only (get-active-ride (rider principal))
  (map-get? active-rides { rider: rider })
)

;; Get protocol statistics
(define-read-only (get-protocol-stats)
  (ok {
    total-vehicles: (var-get total-vehicles),
    total-rides: (var-get total-rides),
    total-zones: (var-get total-zones),
    is-paused: (var-get protocol-paused)
  })
)

;; Check if address is operator
(define-read-only (is-operator (address principal))
  (default-to false (get is-active (map-get? operators { operator: address })))
)

;; Get contribution stats for an address
(define-read-only (get-contributions (contributor principal))
  (map-get? infrastructure-contributions { contributor: contributor })
)

;; Calculate estimated ride cost
(define-read-only (estimate-ride-cost (duration uint) (zone-id uint))
  (let
    (
      (zone (map-get? mobility-zones { zone-id: zone-id }))
    )
    (match zone
      zone-data (ok (calculate-ride-cost duration (get rate-multiplier zone-data)))
      ERR-ZONE-NOT-FOUND
    )
  )
)

;; private functions

;; Validate vehicle type
(define-private (is-valid-vehicle-type (vehicle-type uint))
  (or
    (is-eq vehicle-type VEHICLE-TYPE-SCOOTER)
    (or
      (is-eq vehicle-type VEHICLE-TYPE-EBIKE)
      (is-eq vehicle-type VEHICLE-TYPE-ESKATE)
    )
  )
)

;; Calculate ride cost based on duration and zone multiplier
(define-private (calculate-ride-cost (duration uint) (rate-multiplier uint))
  (let
    (
      (base-cost (* duration BASE-RATE-PER-MINUTE))
      (multiplied-cost (/ (* base-cost rate-multiplier) u100))
    )
    multiplied-cost
  )
)

;; Update infrastructure contributions
(define-private (update-contribution (contributor principal) (amount uint) (vehicle-count uint) (zone-count uint))
  (let
    (
      (current (default-to
        { total-contributed: u0, vehicles-added: u0, zones-created: u0 }
        (map-get? infrastructure-contributions { contributor: contributor })
      ))
    )
    (map-set infrastructure-contributions
      { contributor: contributor }
      {
        total-contributed: (+ (get total-contributed current) amount),
        vehicles-added: (+ (get vehicles-added current) vehicle-count),
        zones-created: (+ (get zones-created current) zone-count)
      }
    )
  )
)

;; Helper function to get minimum of two values
(define-private (min (a uint) (b uint))
  (if (<= a b) a b)
)
