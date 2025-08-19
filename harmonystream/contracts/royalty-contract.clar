;; ========================================
;; Music NFT with Royalties Contract
;; Track ownership and automatic royalty distribution
;; ========================================

;; Define the music NFT
(define-non-fungible-token music-nft uint)

;; Data variables
(define-data-var track-counter uint u0)
(define-data-var contract-owner principal tx-sender)
(define-data-var platform-fee uint u250) ;; 2.5% platform fee
(define-data-var streaming-active bool true)

;; Track information and metadata
(define-map track-info
  { token-id: uint }
  {
    artist: principal,
    title: (string-ascii 100),
    album: (string-ascii 100),
    genre: (string-ascii 32),
    duration: uint, ;; in seconds
    release-date: uint,
    royalty-percent: uint, ;; basis points (100 = 1%)
    total-plays: uint,
    total-revenue: uint,
    ipfs-hash: (string-ascii 64),
    is-explicit: bool,
    collaborators: (list 5 principal),
    license-type: (string-ascii 32)
  }
)

;; Extended track metadata
(define-map track-metadata
  { token-id: uint }
  {
    description: (string-ascii 512),
    lyrics-hash: (optional (string-ascii 64)),
    cover-art-hash: (string-ascii 64),
    producer-credits: (string-ascii 256),
    recording-date: uint,
    studio-location: (string-ascii 64),
    instruments-used: (string-ascii 256),
    mood-tags: (list 10 (string-ascii 16)),
    bpm: uint,
    key-signature: (string-ascii 8)
  }
)

;; Royalty distribution system
(define-map royalty-splits
  { token-id: uint }
  {
    artist-share: uint,     ;; basis points
    producer-share: uint,   ;; basis points
    songwriter-share: uint, ;; basis points
    label-share: uint,      ;; basis points
    collaborator-shares: (list 5 { collaborator: principal, share: uint })
  }
)

;; Streaming and revenue tracking
(define-map play-sessions
  { token-id: uint, session-id: uint }
  {
    listener: principal,
    play-duration: uint, ;; seconds played
    timestamp: uint,
    payment-amount: uint,
    location: (string-ascii 32),
    device-type: (string-ascii 16)
  }
)

(define-data-var session-counter uint u0)

;; Royalty earnings tracking
(define-map royalty-earnings
  { token-id: uint, recipient: principal }
  { 
    total-earned: uint,
    last-payout: uint,
    pending-amount: uint,
    total-payouts: uint
  }
)

;; Licensing and usage rights
(define-map usage-licenses
  { token-id: uint, license-id: uint }
  {
    licensee: principal,
    license-type: (string-ascii 32), ;; "sync", "mechanical", "performance", etc.
    usage-scope: (string-ascii 128),
    fee-amount: uint,
    start-date: uint,
    end-date: uint,
    territory: (string-ascii 64),
    is-exclusive: bool,
    is-active: bool
  }
)

(define-data-var license-counter uint u0)

;; Playlist and compilation system
(define-map playlists
  { playlist-id: uint }
  {
    creator: principal,
    name: (string-ascii 64),
    description: (string-ascii 256),
    tracks: (list 50 uint),
    is-public: bool,
    created-at: uint,
    total-plays: uint,
    cover-image: (string-ascii 64)
  }
)

(define-data-var playlist-counter uint u0)

;; Fan engagement and support
(define-map fan-support
  { token-id: uint, supporter: principal }
  {
    total-tips: uint,
    tip-count: uint,
    first-support: uint,
    last-support: uint,
    favorite: bool
  }
)

;; Chart and ranking system
(define-map weekly-charts
  { week: uint, position: uint }
  {
    token-id: uint,
    plays-this-week: uint,
    revenue-this-week: uint
  }
)

;; Constants
(define-constant ERR-NOT-AUTHORIZED (err u401))
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-INVALID-ROYALTY (err u400))
(define-constant ERR-INSUFFICIENT-PAYMENT (err u402))
(define-constant ERR-STREAMING-INACTIVE (err u403))
(define-constant ERR-INVALID-DURATION (err u405))
(define-constant ERR-LICENSE-EXPIRED (err u406))
(define-constant ERR-ALREADY-EXISTS (err u409))

;; Administrative functions
(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (<= new-fee u1000) ERR-INVALID-ROYALTY) ;; Max 10% fee
    (var-set platform-fee new-fee)
    (ok new-fee)
  )
)

(define-public (toggle-streaming)
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (var-set streaming-active (not (var-get streaming-active)))
    (ok (var-get streaming-active))
  )
)

;; Mint music NFT
(define-public (mint-music-nft 
    (recipient principal) 
    (title (string-ascii 100)) 
    (album (string-ascii 100))
    (genre (string-ascii 32))
    (duration uint) 
    (royalty-percent uint)
    (ipfs-hash (string-ascii 64))
    (cover-art-hash (string-ascii 64))
    (collaborators (list 5 principal))
    (is-explicit bool))
  (let ((token-id (+ (var-get track-counter) u1)))
    (asserts! (<= royalty-percent u5000) ERR-INVALID-ROYALTY) ;; Max 50% royalty
    (asserts! (> duration u0) ERR-INVALID-DURATION)
    
    (try! (nft-mint? music-nft token-id recipient))
    
    ;; Store track information
    (map-set track-info
      { token-id: token-id }
      {
        artist: tx-sender,
        title: title,
        album: album,
        genre: genre,
        duration: duration,
        release-date: block-height,
        royalty-percent: royalty-percent,
        total-plays: u0,
        total-revenue: u0,
        ipfs-hash: ipfs-hash,
        is-explicit: is-explicit,
        collaborators: collaborators,
        license-type: "standard"
      }
    )
    
    ;; Store extended metadata
    (map-set track-metadata
      { token-id: token-id }
      {
        description: "",
        lyrics-hash: none,
        cover-art-hash: cover-art-hash,
        producer-credits: "",
        recording-date: block-height,
        studio-location: "",
        instruments-used: "",
        mood-tags: (list),
        bpm: u120,
        key-signature: "C"
      }
    )
    
    ;; Initialize royalty splits (default: 100% to artist)
    (map-set royalty-splits
      { token-id: token-id }
      {
        artist-share: u10000, ;; 100%
        producer-share: u0,
        songwriter-share: u0,
        label-share: u0,
        collaborator-shares: (list)
      }
    )
    
    ;; Initialize earnings tracking
    (map-set royalty-earnings
      { token-id: token-id, recipient: tx-sender }
      {
        total-earned: u0,
        last-payout: u0,
        pending-amount: u0,
        total-payouts: u0
      }
    )
    
    (var-set track-counter token-id)
    (ok token-id)
  )
)

;; Stream/play track with payment
(define-public (play-track (token-id uint) (play-duration uint) (payment-amount uint))
  (let (
    (track (unwrap! (map-get? track-info { token-id: token-id }) ERR-NOT-FOUND))
    (current-plays (get total-plays track))
    (current-revenue (get total-revenue track))
    (session-id (+ (var-get session-counter) u1))
    (platform-fee-amount (/ (* payment-amount (var-get platform-fee)) u10000))
    (royalty-amount (- payment-amount platform-fee-amount))
  )
    (asserts! (var-get streaming-active) ERR-STREAMING-INACTIVE)
    (asserts! (> payment-amount u0) ERR-INSUFFICIENT-PAYMENT)
    (asserts! (<= play-duration (get duration track)) ERR-INVALID-DURATION)
    
    ;; Transfer platform fee
    (try! (stx-transfer? platform-fee-amount tx-sender (var-get contract-owner)))
    
    ;; Distribute royalties
    (try! (distribute-royalties token-id royalty-amount))
    
    ;; Record play session
    (map-set play-sessions
      { token-id: token-id, session-id: session-id }
      {
        listener: tx-sender,
        play-duration: play-duration,
        timestamp: block-height,
        payment-amount: payment-amount,
        location: "unknown",
        device-type: "web"
      }
    )
    
    ;; Update track statistics
    (map-set track-info
      { token-id: token-id }
      (merge track {
        total-plays: (+ current-plays u1),
        total-revenue: (+ current-revenue payment-amount)
      })
    )
    
    (var-set session-counter session-id)
    (ok session-id)
  )
)

;; Distribute royalties among stakeholders
(define-private (distribute-royalties (token-id uint) (amount uint))
  (let (
    (splits (unwrap! (map-get? royalty-splits { token-id: token-id }) ERR-NOT-FOUND))
    (track (unwrap! (map-get? track-info { token-id: token-id }) ERR-NOT-FOUND))
    (artist (get artist track))
    (artist-amount (/ (* amount (get artist-share splits)) u10000))
  )
    ;; Pay artist share
    (if (> artist-amount u0)
      (begin
        (try! (stx-transfer? artist-amount tx-sender artist))
        (update-earnings token-id artist artist-amount)
      )
      true
    )
    
    ;; Distribute to collaborators
    (try! (distribute-collaborator-shares token-id amount (get collaborator-shares splits)))
    
    (ok true)
  )
)

;; Helper function to distribute collaborator shares
(define-private (distribute-collaborator-shares 
    (token-id uint) 
    (total-amount uint) 
    (shares (list 5 { collaborator: principal, share: uint })))
  (get result (fold distribute-single-share shares { token-id: token-id, amount: total-amount, result: (ok total-amount) }))
)

(define-private (distribute-single-share 
    (share-info { collaborator: principal, share: uint })
    (context { token-id: uint, amount: uint, result: (response uint uint) }))
  (match (get result context)
    success-amount (let (
      (collaborator (get collaborator share-info))
      (share-amount (/ (* (get amount context) (get share share-info)) u10000))
      (token-id (get token-id context))
    )
      (if (> share-amount u0)
        (match (stx-transfer? share-amount tx-sender collaborator)
          success (begin
            (update-earnings token-id collaborator share-amount)
            { token-id: token-id, amount: (get amount context), result: (ok success-amount) }
          )
          error { token-id: token-id, amount: (get amount context), result: (err error) }
        )
        { token-id: token-id, amount: (get amount context), result: (ok success-amount) }
      )
    )
    error { token-id: (get token-id context), amount: (get amount context), result: (err error) }
  )
)

;; Update earnings tracking
(define-private (update-earnings (token-id uint) (recipient principal) (amount uint))
  (let (
    (current-earnings (default-to 
      { total-earned: u0, last-payout: u0, pending-amount: u0, total-payouts: u0 }
      (map-get? royalty-earnings { token-id: token-id, recipient: recipient })
    ))
  )
    (map-set royalty-earnings
      { token-id: token-id, recipient: recipient }
      {
        total-earned: (+ (get total-earned current-earnings) amount),
        last-payout: block-height,
        pending-amount: u0,
        total-payouts: (+ (get total-payouts current-earnings) u1)
      }
    )
  )
)

;; Set royalty splits for a track
(define-public (set-royalty-splits 
    (token-id uint)
    (artist-share uint)
    (producer-share uint)
    (songwriter-share uint)
    (label-share uint)
    (collaborator-shares (list 5 { collaborator: principal, share: uint })))
  (let (
    (track (unwrap! (map-get? track-info { token-id: token-id }) ERR-NOT-FOUND))
    (total-shares (+ artist-share producer-share songwriter-share label-share))
    (collaborator-total (fold sum-collaborator-shares collaborator-shares u0))
  )
    (asserts! (is-eq tx-sender (get artist track)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (+ total-shares collaborator-total) u10000) ERR-INVALID-ROYALTY)
    
    (map-set royalty-splits
      { token-id: token-id }
      {
        artist-share: artist-share,
        producer-share: producer-share,
        songwriter-share: songwriter-share,
        label-share: label-share,
        collaborator-shares: collaborator-shares
      }
    )
    (ok true)
  )
)

(define-private (sum-collaborator-shares 
    (share-info { collaborator: principal, share: uint })
    (total uint))
  (+ total (get share share-info))
)

;; Create usage license
(define-public (create-license 
    (token-id uint)
    (licensee principal)
    (license-type (string-ascii 32))
    (usage-scope (string-ascii 128))
    (fee-amount uint)
    (duration-blocks uint)
    (territory (string-ascii 64))
    (is-exclusive bool))
  (let (
    (track (unwrap! (map-get? track-info { token-id: token-id }) ERR-NOT-FOUND))
    (license-id (+ (var-get license-counter) u1))
  )
    (asserts! (is-eq tx-sender (get artist track)) ERR-NOT-AUTHORIZED)
    (asserts! (> fee-amount u0) ERR-INSUFFICIENT-PAYMENT)
    
    ;; Collect license fee
    (try! (stx-transfer? fee-amount licensee tx-sender))
    
    (map-set usage-licenses
      { token-id: token-id, license-id: license-id }
      {
        licensee: licensee,
        license-type: license-type,
        usage-scope: usage-scope,
        fee-amount: fee-amount,
        start-date: block-height,
        end-date: (+ block-height duration-blocks),
        territory: territory,
        is-exclusive: is-exclusive,
        is-active: true
      }
    )
    
    (var-set license-counter license-id)
    (ok license-id)
  )
)

;; Fan tipping system
(define-public (tip-artist (token-id uint) (tip-amount uint))
  (let (
    (track (unwrap! (map-get? track-info { token-id: token-id }) ERR-NOT-FOUND))
    (artist (get artist track))
    (current-support (default-to 
      { total-tips: u0, tip-count: u0, first-support: u0, last-support: u0, favorite: false }
      (map-get? fan-support { token-id: token-id, supporter: tx-sender })
    ))
  )
    (asserts! (> tip-amount u0) ERR-INSUFFICIENT-PAYMENT)
    
    ;; Transfer tip to artist
    (try! (stx-transfer? tip-amount tx-sender artist))
    
    ;; Update fan support record
    (map-set fan-support
      { token-id: token-id, supporter: tx-sender }
      {
        total-tips: (+ (get total-tips current-support) tip-amount),
        tip-count: (+ (get tip-count current-support) u1),
        first-support: (if (is-eq (get tip-count current-support) u0) 
          block-height 
          (get first-support current-support)),
        last-support: block-height,
        favorite: (get favorite current-support)
      }
    )
    
    ;; Update artist earnings
    (update-earnings token-id artist tip-amount)
    
    (ok true)
  )
)

;; Create playlist
(define-public (create-playlist 
    (name (string-ascii 64))
    (description (string-ascii 256))
    (tracks (list 50 uint))
    (is-public bool)
    (cover-image (string-ascii 64)))
  (let ((playlist-id (+ (var-get playlist-counter) u1)))
    (map-set playlists
      { playlist-id: playlist-id }
      {
        creator: tx-sender,
        name: name,
        description: description,
        tracks: tracks,
        is-public: is-public,
        created-at: block-height,
        total-plays: u0,
        cover-image: cover-image
      }
    )
    
    (var-set playlist-counter playlist-id)
    (ok playlist-id)
  )
)

;; Add track to playlist
(define-public (add-to-playlist (playlist-id uint) (token-id uint))
  (let (
    (playlist (unwrap! (map-get? playlists { playlist-id: playlist-id }) ERR-NOT-FOUND))
    (current-tracks (get tracks playlist))
  )
    (asserts! (is-eq tx-sender (get creator playlist)) ERR-NOT-AUTHORIZED)
    (asserts! (is-some (map-get? track-info { token-id: token-id })) ERR-NOT-FOUND)
    
    (let ((new-tracks (unwrap! (as-max-len? (append current-tracks token-id) u50) ERR-INVALID-DURATION)))
      (map-set playlists
        { playlist-id: playlist-id }
        (merge playlist { tracks: new-tracks })
      )
      (ok true)
    )
  )
)

;; Set track as favorite
(define-public (toggle-favorite (token-id uint))
  (let (
    (current-support (default-to 
      { total-tips: u0, tip-count: u0, first-support: u0, last-support: u0, favorite: false }
      (map-get? fan-support { token-id: token-id, supporter: tx-sender })
    ))
  )
    (asserts! (is-some (map-get? track-info { token-id: token-id })) ERR-NOT-FOUND)
    
    (map-set fan-support
      { token-id: token-id, supporter: tx-sender }
      (merge current-support { 
        favorite: (not (get favorite current-support)),
        first-support: (if (is-eq (get tip-count current-support) u0) 
          block-height 
          (get first-support current-support))
      })
    )
    (ok (not (get favorite current-support)))
  )
)

;; Update track metadata
(define-public (update-metadata 
    (token-id uint)
    (description (string-ascii 512))
    (producer-credits (string-ascii 256))
    (instruments-used (string-ascii 256))
    (mood-tags (list 10 (string-ascii 16)))
    (bpm uint))
  (let (
    (track (unwrap! (map-get? track-info { token-id: token-id }) ERR-NOT-FOUND))
    (current-metadata (unwrap! (map-get? track-metadata { token-id: token-id }) ERR-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender (get artist track)) ERR-NOT-AUTHORIZED)
    
    (map-set track-metadata
      { token-id: token-id }
      (merge current-metadata {
        description: description,
        producer-credits: producer-credits,
        instruments-used: instruments-used,
        mood-tags: mood-tags,
        bpm: bpm
      })
    )
    (ok true)
  )
)

;; Read-only functions
(define-read-only (get-track-info (token-id uint))
  (map-get? track-info { token-id: token-id })
)

(define-read-only (get-track-metadata (token-id uint))
  (map-get? track-metadata { token-id: token-id })
)

(define-read-only (get-royalty-splits (token-id uint))
  (map-get? royalty-splits { token-id: token-id })
)

(define-read-only (get-earnings (token-id uint) (recipient principal))
  (map-get? royalty-earnings { token-id: token-id, recipient: recipient })
)

(define-read-only (get-play-session (token-id uint) (session-id uint))
  (map-get? play-sessions { token-id: token-id, session-id: session-id })
)

(define-read-only (get-license (token-id uint) (license-id uint))
  (map-get? usage-licenses { token-id: token-id, license-id: license-id })
)

(define-read-only (get-playlist (playlist-id uint))
  (map-get? playlists { playlist-id: playlist-id })
)

(define-read-only (get-fan-support (token-id uint) (supporter principal))
  (map-get? fan-support { token-id: token-id, supporter: supporter })
)

(define-read-only (get-platform-info)
  {
    total-tracks: (var-get track-counter),
    platform-fee: (var-get platform-fee),
    streaming-active: (var-get streaming-active),
    total-playlists: (var-get playlist-counter),
    total-licenses: (var-get license-counter),
    owner: (var-get contract-owner)
  }
)