;; title: cave_diving_tour_registry
;; version: 1.0.0
;; summary: Smart contract for Cave Diving Tour Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-TOUR u400)
(define-constant ERR-CAPACITY-FULL u402)
(define-constant ERR-ALREADY-REGISTERED u403)

(define-map tours
  { tour-id: uint }
  {
    guide: principal,
    cave-name: (string-ascii 100),
    max-divers: uint,
    current-divers: uint,
    difficulty-level: uint,
    price-per-person: uint,
    created-at: uint,
    is-active: bool
  }
)

(define-map tour-registrations
  { tour-id: uint, diver: principal }
  {
    registered-at: uint,
    status: (string-ascii 20)
  }
)

(define-map guide-tours
  { guide: principal }
  { tour-count: uint }
)

(define-data-var next-tour-id uint u1)

(define-public (create-tour (cave-name (string-ascii 100)) (max-divers uint) (difficulty-level uint) (price-per-person uint))
  (let (
    (tour-id (var-get next-tour-id))
  )
    (if (and (> max-divers u0) (> difficulty-level u0) (<= difficulty-level u5))
      (begin
        (map-set tours
          { tour-id: tour-id }
          {
            guide: tx-sender,
            cave-name: cave-name,
            max-divers: max-divers,
            current-divers: u0,
            difficulty-level: difficulty-level,
            price-per-person: price-per-person,
            created-at: burn-block-height,
            is-active: true
          }
        )
        (var-set next-tour-id (+ tour-id u1))
        (ok tour-id)
      )
      (err ERR-INVALID-TOUR)
    )
  )
)

(define-public (register-diver (tour-id uint))
  (let (
    (tour (map-get? tours { tour-id: tour-id }))
  )
    (match tour
      tour-data
        (if (>= (get current-divers tour-data) (get max-divers tour-data))
          (err ERR-CAPACITY-FULL)
          (begin
            (map-set tour-registrations
              { tour-id: tour-id, diver: tx-sender }
              { registered-at: burn-block-height, status: "confirmed" }
            )
            (map-set tours
              { tour-id: tour-id }
              (merge tour-data { current-divers: (+ (get current-divers tour-data) u1) })
            )
            (ok true)
          )
        )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (cancel-tour (tour-id uint))
  (let (
    (tour (map-get? tours { tour-id: tour-id }))
  )
    (match tour
      tour-data
        (if (is-eq (get guide tour-data) tx-sender)
          (begin
            (map-set tours
              { tour-id: tour-id }
              (merge tour-data { is-active: false })
            )
            (ok true)
          )
          (err ERR-UNAUTHORIZED)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (unregister-diver (tour-id uint))
  (let (
    (registration (map-get? tour-registrations { tour-id: tour-id, diver: tx-sender }))
    (tour (map-get? tours { tour-id: tour-id }))
  )
    (match registration
      reg-data
        (match tour
          tour-data
            (begin
              (map-delete tour-registrations { tour-id: tour-id, diver: tx-sender })
              (map-set tours
                { tour-id: tour-id }
                (merge tour-data { current-divers: (- (get current-divers tour-data) u1) })
              )
              (ok true)
            )
          (err ERR-NOT-FOUND)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-tour (tour-id uint))
  (map-get? tours { tour-id: tour-id })
)

(define-read-only (get-registration (tour-id uint) (diver principal))
  (map-get? tour-registrations { tour-id: tour-id, diver: diver })
)

(define-read-only (get-available-spots (tour-id uint))
  (let (
    (tour (map-get? tours { tour-id: tour-id }))
  )
    (match tour
      tour-data
        (ok (- (get max-divers tour-data) (get current-divers tour-data)))
      (err ERR-NOT-FOUND)
    )
  )
)
