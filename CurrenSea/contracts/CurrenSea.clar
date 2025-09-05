;; CurrenSea - Ocean-Themed Decentralized Exchange
;; A marine-inspired DEX for deep liquidity trading

;; Constants
(define-constant ocean-keeper tx-sender)
(define-constant err-keeper-only (err u200))
(define-constant err-unauthorized-vessel (err u201))
(define-constant err-invalid-tide (err u202))
(define-constant err-shallow-waters (err u203))
(define-constant err-reef-not-found (err u204))
(define-constant err-forbidden-current (err u205))
(define-constant err-tsunami-protection (err u206))
(define-constant err-reef-occupied (err u207))
(define-constant err-dried-lagoon (err u208))
(define-constant err-invalid-depth (err u209))
(define-constant err-storm-warning (err u210))

;; Data Variables
(define-data-var ocean-frozen bool false)
(define-data-var tide-fee uint u25) ;; 0.25% trading fee
(define-data-var active-reefs uint u0)

;; Data Maps
(define-map coral-reefs
  { current-a: principal, current-b: principal }
  {
    depth-a: uint,
    depth-b: uint,
    coral-growth: uint,
    treasure-a: uint,
    treasure-b: uint,
    spawned-at: uint
  }
)

(define-map diver-stakes
  { diver: principal, current-a: principal, current-b: principal }
  { coral-pieces: uint }
)

(define-map blessed-currents principal bool)

(define-map reef-registry
  { current-a: principal, current-b: principal }
  bool
)

;; Private Functions
(define-private (is-ocean-keeper)
  (is-eq tx-sender ocean-keeper)
)

(define-private (is-storm-active)
  (var-get ocean-frozen)
)

(define-private (flow-order (current-a principal) (current-b principal))
  (if (< (unwrap-panic (to-consensus-buff? current-a)) 
         (unwrap-panic (to-consensus-buff? current-b)))
    { current-a: current-a, current-b: current-b }
    { current-a: current-b, current-b: current-a }
  )
)

(define-private (calculate-wave-exchange (tide-in uint) (depth-in uint) (depth-out uint))
  (let (
    (fee-adjusted-tide (- tide-in (/ (* tide-in (var-get tide-fee)) u10000)))
    (wave-force (* fee-adjusted-tide depth-out))
    (resistance (+ depth-in fee-adjusted-tide))
  )
    (/ wave-force resistance)
  )
)

(define-private (spawn-initial-coral (depth-a uint) (depth-b uint))
  (if (< depth-a depth-b)
    depth-a
    depth-b
  )
)

;; Public Functions

;; Ocean Management
(define-public (freeze-ocean (frozen bool))
  (begin
    (asserts! (is-ocean-keeper) err-keeper-only)
    (ok (var-set ocean-frozen frozen))
  )
)

(define-public (adjust-tide-fee (new-tide-fee uint))
  (begin
    (asserts! (is-ocean-keeper) err-keeper-only)
    (asserts! (<= new-tide-fee u800) err-invalid-depth) ;; Max 8%
    (ok (var-set tide-fee new-tide-fee))
  )
)

(define-public (bless-current (current principal))
  (begin
    (asserts! (is-ocean-keeper) err-keeper-only)
    (ok (map-set blessed-currents current true))
  )
)

(define-public (curse-current (current principal))
  (begin
    (asserts! (is-ocean-keeper) err-keeper-only)
    (ok (map-set blessed-currents current false))
  )
)

;; Reef Creation and Management
(define-public (spawn-reef (current-a principal) (current-b principal) (depth-a uint) (depth-b uint))
  (let (
    (ordered-flow (flow-order current-a current-b))
    (reef-coords { current-a: (get current-a ordered-flow), current-b: (get current-b ordered-flow) })
    (initial-coral (spawn-initial-coral depth-a depth-b))
  )
    (asserts! (not (is-storm-active)) err-storm-warning)
    (asserts! (> depth-a u0) err-invalid-tide)
    (asserts! (> depth-b u0) err-invalid-tide)
    (asserts! (is-none (map-get? coral-reefs reef-coords)) err-reef-occupied)
    
    ;; Create the reef
    (map-set coral-reefs reef-coords {
      depth-a: depth-a,
      depth-b: depth-b,
      coral-growth: initial-coral,
      treasure-a: u0,
      treasure-b: u0,
      spawned-at: stacks-block-height
    })
    
    ;; Register reef existence
    (map-set reef-registry reef-coords true)
    
    ;; Grant initial coral to spawner
    (map-set diver-stakes
      { diver: tx-sender, current-a: (get current-a ordered-flow), current-b: (get current-b ordered-flow) }
      { coral-pieces: initial-coral }
    )
    
    ;; Count new reef
    (var-set active-reefs (+ (var-get active-reefs) u1))
    
    (ok initial-coral)
  )
)

(define-public (dive-deeper (current-a principal) (current-b principal) (depth-a uint) (depth-b uint) (min-coral uint))
  (let (
    (ordered-flow (flow-order current-a current-b))
    (reef-coords { current-a: (get current-a ordered-flow), current-b: (get current-b ordered-flow) })
    (reef-state (unwrap! (map-get? coral-reefs reef-coords) err-reef-not-found))
    (diver-coords { diver: tx-sender, current-a: (get current-a ordered-flow), current-b: (get current-b ordered-flow) })
    (current-coral (default-to u0 (get coral-pieces (map-get? diver-stakes diver-coords))))
    (coral-from-a (/ (* depth-a (get coral-growth reef-state)) (get depth-a reef-state)))
    (coral-from-b (/ (* depth-b (get coral-growth reef-state)) (get depth-b reef-state)))
    (new-coral (if (< coral-from-a coral-from-b) coral-from-a coral-from-b))
  )
    (asserts! (not (is-storm-active)) err-storm-warning)
    (asserts! (> depth-a u0) err-invalid-tide)
    (asserts! (> depth-b u0) err-invalid-tide)
    (asserts! (>= new-coral min-coral) err-tsunami-protection)
    
    ;; Update reef depths
    (map-set coral-reefs reef-coords
      (merge reef-state {
        depth-a: (+ (get depth-a reef-state) depth-a),
        depth-b: (+ (get depth-b reef-state) depth-b),
        coral-growth: (+ (get coral-growth reef-state) new-coral)
      })
    )
    
    ;; Update diver's coral
    (map-set diver-stakes diver-coords { coral-pieces: (+ current-coral new-coral) })
    
    (ok new-coral)
  )
)

(define-public (surface-from-depths (current-a principal) (current-b principal) (coral-to-break uint) (min-depth-a uint) (min-depth-b uint))
  (let (
    (ordered-flow (flow-order current-a current-b))
    (reef-coords { current-a: (get current-a ordered-flow), current-b: (get current-b ordered-flow) })
    (reef-state (unwrap! (map-get? coral-reefs reef-coords) err-reef-not-found))
    (diver-coords { diver: tx-sender, current-a: (get current-a ordered-flow), current-b: (get current-b ordered-flow) })
    (diver-coral-data (unwrap! (map-get? diver-stakes diver-coords) err-shallow-waters))
    (retrieved-depth-a (/ (* coral-to-break (get depth-a reef-state)) (get coral-growth reef-state)))
    (retrieved-depth-b (/ (* coral-to-break (get depth-b reef-state)) (get coral-growth reef-state)))
  )
    (asserts! (not (is-storm-active)) err-storm-warning)
    (asserts! (> coral-to-break u0) err-invalid-tide)
    (asserts! (>= (get coral-pieces diver-coral-data) coral-to-break) err-shallow-waters)
    (asserts! (>= retrieved-depth-a min-depth-a) err-tsunami-protection)
    (asserts! (>= retrieved-depth-b min-depth-b) err-tsunami-protection)
    
    ;; Update reef state
    (map-set coral-reefs reef-coords
      (merge reef-state {
        depth-a: (- (get depth-a reef-state) retrieved-depth-a),
        depth-b: (- (get depth-b reef-state) retrieved-depth-b),
        coral-growth: (- (get coral-growth reef-state) coral-to-break)
      })
    )
    
    ;; Update diver's coral
    (map-set diver-stakes diver-coords 
      { coral-pieces: (- (get coral-pieces diver-coral-data) coral-to-break) }
    )
    
    (ok { depth-a: retrieved-depth-a, depth-b: retrieved-depth-b })
  )
)

;; Wave Trading Functions
(define-public (ride-wave-exact (current-in principal) (current-out principal) (tide-in uint) (min-tide-out uint))
  (let (
    (ordered-flow (flow-order current-in current-out))
    (reef-coords { current-a: (get current-a ordered-flow), current-b: (get current-b ordered-flow) })
    (reef-state (unwrap! (map-get? coral-reefs reef-coords) err-reef-not-found))
    (is-current-a-in (is-eq current-in (get current-a ordered-flow)))
    (depth-in (if is-current-a-in (get depth-a reef-state) (get depth-b reef-state)))
    (depth-out (if is-current-a-in (get depth-b reef-state) (get depth-a reef-state)))
    (tide-out (calculate-wave-exchange tide-in depth-in depth-out))
    (treasure-fee (/ (* tide-in (var-get tide-fee)) u10000))
  )
    (asserts! (not (is-storm-active)) err-storm-warning)
    (asserts! (> tide-in u0) err-invalid-tide)
    (asserts! (>= tide-out min-tide-out) err-tsunami-protection)
    (asserts! (> depth-out tide-out) err-dried-lagoon)
    
    ;; Update reef state and treasure
    (map-set coral-reefs reef-coords
      (if is-current-a-in
        (merge reef-state {
          depth-a: (+ (get depth-a reef-state) tide-in),
          depth-b: (- (get depth-b reef-state) tide-out),
          treasure-a: (+ (get treasure-a reef-state) treasure-fee)
        })
        (merge reef-state {
          depth-a: (- (get depth-a reef-state) tide-out),
          depth-b: (+ (get depth-b reef-state) tide-in),
          treasure-b: (+ (get treasure-b reef-state) treasure-fee)
        })
      )
    )
    
    (ok tide-out)
  )
)

(define-public (create-wave-exact (current-in principal) (current-out principal) (tide-out uint) (max-tide-in uint))
  (let (
    (ordered-flow (flow-order current-in current-out))
    (reef-coords { current-a: (get current-a ordered-flow), current-b: (get current-b ordered-flow) })
    (reef-state (unwrap! (map-get? coral-reefs reef-coords) err-reef-not-found))
    (is-current-a-in (is-eq current-in (get current-a ordered-flow)))
    (depth-in (if is-current-a-in (get depth-a reef-state) (get depth-b reef-state)))
    (depth-out (if is-current-a-in (get depth-b reef-state) (get depth-a reef-state)))
    (tide-in-required (+ (/ (* tide-out depth-in) (- depth-out tide-out)) u1))
    (treasure-fee (/ (* tide-in-required (var-get tide-fee)) u10000))
  )
    (asserts! (not (is-storm-active)) err-storm-warning)
    (asserts! (> tide-out u0) err-invalid-tide)
    (asserts! (<= tide-in-required max-tide-in) err-tsunami-protection)
    (asserts! (> depth-out tide-out) err-dried-lagoon)
    
    ;; Update reef state and treasure
    (map-set coral-reefs reef-coords
      (if is-current-a-in
        (merge reef-state {
          depth-a: (+ (get depth-a reef-state) tide-in-required),
          depth-b: (- (get depth-b reef-state) tide-out),
          treasure-a: (+ (get treasure-a reef-state) treasure-fee)
        })
        (merge reef-state {
          depth-a: (- (get depth-a reef-state) tide-out),
          depth-b: (+ (get depth-b reef-state) tide-in-required),
          treasure-b: (+ (get treasure-b reef-state) treasure-fee)
        })
      )
    )
    
    (ok tide-in-required)
  )
)

;; Read-only Functions
(define-read-only (explore-reef (current-a principal) (current-b principal))
  (let (
    (ordered-flow (flow-order current-a current-b))
    (reef-coords { current-a: (get current-a ordered-flow), current-b: (get current-b ordered-flow) })
  )
    (map-get? coral-reefs reef-coords)
  )
)

(define-read-only (check-diver-coral (diver principal) (current-a principal) (current-b principal))
  (let (
    (ordered-flow (flow-order current-a current-b))
    (diver-coords { diver: diver, current-a: (get current-a ordered-flow), current-b: (get current-b ordered-flow) })
  )
    (default-to u0 (get coral-pieces (map-get? diver-stakes diver-coords)))
  )
)

(define-read-only (forecast-wave (current-in principal) (current-out principal) (tide-in uint))
  (let (
    (ordered-flow (flow-order current-in current-out))
    (reef-coords { current-a: (get current-a ordered-flow), current-b: (get current-b ordered-flow) })
    (reef-state (map-get? coral-reefs reef-coords))
  )
    (match reef-state
      reef
      (let (
        (is-current-a-in (is-eq current-in (get current-a ordered-flow)))
        (depth-in (if is-current-a-in (get depth-a reef) (get depth-b reef)))
        (depth-out (if is-current-a-in (get depth-b reef) (get depth-a reef)))
      )
        (ok (calculate-wave-exchange tide-in depth-in depth-out))
      )
      err-reef-not-found
    )
  )
)

(define-read-only (ocean-status)
  {
    keeper: ocean-keeper,
    frozen: (var-get ocean-frozen),
    tide-fee: (var-get tide-fee),
    active-reefs: (var-get active-reefs)
  }
)

(define-read-only (reef-exists (current-a principal) (current-b principal))
  (let (
    (ordered-flow (flow-order current-a current-b))
    (reef-coords { current-a: (get current-a ordered-flow), current-b: (get current-b ordered-flow) })
  )
    (default-to false (map-get? reef-registry reef-coords))
  )
)

(define-read-only (is-current-blessed (current principal))
  (default-to false (map-get? blessed-currents current))
)