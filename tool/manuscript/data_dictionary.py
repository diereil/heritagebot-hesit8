"""HeritageBot - Data Dictionary content for the manuscript, taken from the
real Cloud Firestore model (lib/models/*.dart and the services that write
the documents). Rows: (field, constraints, data type, allow nulls, description).
"""

TABLES = [
    ("USERS", "users", [
        ("uid", "PK", "string", "No", "Firebase Authentication user ID; also the document ID."),
        ("fullName", "Not Null", "string", "No", "Full name of the user."),
        ("email", "Unique, Not Null", "string", "No", "Email address used to sign in."),
        ("role", "Not Null", "string", "No", "Account type: tourist, community_contributor, or admin."),
        ("preferredLanguage", "Not Null", "string", "No", "Code of the user's preferred language, such as en or fil."),
        ("accountStatus", "Not Null", "string", "No", "State of the account: active or suspended."),
        ("photoUrl", "Optional", "string", "Yes", "Link to the user's profile photo."),
        ("createdAtMillis", "Not Null", "number", "No", "Date and time the profile was created (milliseconds)."),
        ("updatedAtMillis", "Not Null", "number", "No", "Date and time the profile was last updated (milliseconds)."),
    ], "The USERS collection stores the profile of every tourist, community contributor, and "
       "administrator. Each document uses the user's Firebase Authentication ID as its document ID, "
       "so sign-in details such as the password are kept by Firebase Authentication and not in the "
       "database. The role field decides which screens the user can open."),

    ("BOOKMARKS", "users/{uid}/bookmarks", [
        ("siteId", "PK, FK", "string", "No", "ID of the saved heritage site; also the document ID (references heritage_sites)."),
        ("uid (parent)", "FK", "string", "No", "Owner of the bookmark; the record is stored under users/{uid}/bookmarks."),
        ("siteName", "Not Null", "string", "No", "Name of the saved heritage site."),
        ("location", "Not Null", "string", "No", "Address of the saved heritage site."),
        ("isTesting", "Not Null", "boolean", "No", "Whether the site is a development test location."),
        ("createdAtMillis", "Not Null", "number", "No", "Date and time the site was bookmarked (milliseconds)."),
    ], "The BOOKMARKS subcollection stores the heritage sites that a user saved for later. It is kept "
       "under each user's document, so every user sees only their own bookmarks, and the site ID is "
       "used as the document ID so a site cannot be saved twice."),

    ("JOURNAL ENTRIES", "users/{uid}/journal_entries", [
        ("id", "PK", "string", "No", "Unique ID of the journal entry."),
        ("userId", "FK", "string", "No", "Owner of the entry (references users)."),
        ("placeId", "FK", "string", "No", "Heritage site the memory is about (references heritage_sites)."),
        ("placeName", "Not Null", "string", "No", "Name of the heritage site."),
        ("letter", "Not Null", "string", "No", "Text of the personal memory written by the user."),
        ("imagePaths", "Optional", "array<string>", "Yes", "Locations of the attached photos on the device."),
        ("videoPaths", "Optional", "array<string>", "Yes", "Locations of the attached videos on the device."),
        ("createdAt", "Not Null", "string", "No", "Date and time the entry was written, as text."),
        ("createdAtMillis", "Not Null", "number", "No", "Date and time the entry was written (milliseconds)."),
    ], "The JOURNAL ENTRIES subcollection stores the personal memories that a tourist records for a "
       "heritage site. The text is saved in Firestore, while attached photos and videos stay on the "
       "user's device and only their file locations are recorded."),

    ("HERITAGE SITES", "heritage_sites", [
        ("id", "PK", "string", "No", "Unique ID of the heritage site; also the document ID."),
        ("name", "Not Null", "string", "No", "Name of the heritage site."),
        ("location", "Not Null", "string", "No", "Address of the heritage site."),
        ("lat", "Not Null", "number", "No", "Latitude of the site, used for location detection."),
        ("lng", "Not Null", "number", "No", "Longitude of the site, used for location detection."),
        ("historicalFacts", "Optional", "string", "Yes", "Short summary of the site's history."),
        ("videoTitle", "Optional", "string", "Yes", "Title of the site's heritage video."),
        ("videoAsset", "Optional", "string", "Yes", "Location or link of the site's heritage video."),
        ("wikipediaTitle", "Optional", "string", "Yes", "Wikipedia article title used for reference links and photos."),
        ("detectionRadiusMeters", "Not Null", "number", "No", "Distance in meters within which a tourist is treated as near the site."),
        ("imageUrls", "Optional", "array<string>", "Yes", "Cloudinary links of the site's photos."),
        ("isTesting", "Not Null", "boolean", "No", "Whether the site is a development test location."),
        ("isActive", "Not Null", "boolean", "No", "Whether the site is shown to tourists."),
        ("createdAtMillis", "Not Null", "number", "No", "Date and time the site was registered (milliseconds)."),
        ("updatedAtMillis", "Not Null", "number", "No", "Date and time the site was last updated (milliseconds)."),
    ], "The HERITAGE SITES collection stores the heritage locations managed by the administrator. "
       "Its coordinates and detection radius are used by the geolocation feature to detect when a "
       "tourist is near or at a site, and its details are shown on the site information screen."),

    ("HISTORICAL CONTENTS", "historical_contents", [
        ("id", "PK", "string", "No", "Unique ID of the historical record."),
        ("siteId", "FK", "string", "No", "Heritage site the record describes (references heritage_sites)."),
        ("siteName", "Not Null", "string", "No", "Name of the heritage site."),
        ("title", "Not Null", "string", "No", "Title of the historical record."),
        ("content", "Not Null", "string", "No", "Verified historical text (at least 30 characters)."),
        ("sourceTitle", "Not Null", "string", "No", "Name of the source or reference of the content."),
        ("sourceUrl", "Optional", "string", "Yes", "HTTPS link to the source."),
        ("category", "Not Null", "string", "No", "Kind of record, such as historical_record."),
        ("languageCode", "Not Null", "string", "No", "Language of the content, such as en."),
        ("sourceType", "Not Null", "string", "No", "Origin of the record, such as curated."),
        ("sourceRefId", "Optional", "string", "Yes", "Reference ID of the original source entry."),
        ("isApproved", "Not Null", "boolean", "No", "Whether the record is approved for AI narrative retrieval."),
        ("embedding", "Not Null", "array<number>", "No", "768-value vector embedding of the content, created with Gemini."),
        ("embeddingModel", "Not Null", "string", "No", "Model that created the embedding (gemini-embedding-001)."),
        ("createdAtMillis", "Not Null", "number", "No", "Date and time the record was added (milliseconds)."),
        ("updatedAtMillis", "Not Null", "number", "No", "Date and time the record was last updated (milliseconds)."),
    ], "The HISTORICAL CONTENTS collection is HeritageBot's AI knowledge base. Each record holds "
       "verified historical text with its source and a vector embedding of that text. When a narrative "
       "is requested, only approved records whose embeddings best match the request are retrieved and "
       "given to the AI, so the narrative stays grounded on verified sources."),

    ("COMMUNITY SUBMISSIONS", "community_submissions", [
        ("id", "PK", "string", "No", "Unique ID of the submitted story."),
        ("contributorId", "FK", "string", "No", "Contributor who submitted the story (references users)."),
        ("contributorName", "Not Null", "string", "No", "Name of the contributor."),
        ("contributorEmail", "Not Null", "string", "No", "Email address of the contributor."),
        ("heritagePlaceId", "FK", "string", "No", "Heritage site the story is about (references heritage_sites)."),
        ("heritagePlaceName", "Not Null", "string", "No", "Name of the heritage site."),
        ("title", "Not Null", "string", "No", "Title of the story (at least 5 characters)."),
        ("story", "Not Null", "string", "No", "Text of the story (at least 80 characters)."),
        ("status", "Not Null", "string", "No", "Review status: pending, approved, or rejected."),
        ("adminFeedback", "Optional", "string", "Yes", "Feedback written by the administrator."),
        ("imageUrls", "Optional", "array<string>", "Yes", "Cloudinary links of up to five attached photos."),
        ("videoUrls", "Optional", "array<string>", "Yes", "Cloudinary links of up to two attached videos."),
        ("createdAtMillis", "Not Null", "number", "No", "Date and time the story was submitted (milliseconds)."),
        ("updatedAtMillis", "Not Null", "number", "No", "Date and time the story was last updated (milliseconds)."),
    ], "The COMMUNITY SUBMISSIONS collection stores the local stories sent by community contributors. "
       "A new story starts as pending and becomes visible to tourists only after an administrator "
       "approves it; attached photos and videos are stored in Cloudinary and only their links are kept here."),

    ("CONTRIBUTOR NOTIFICATIONS", "contributor_notifications/{uid}/items", [
        ("id", "PK", "string", "No", "Unique ID of the notification."),
        ("uid (parent)", "FK", "string", "No", "Contributor who receives the notification (references users)."),
        ("submissionId", "FK", "string", "No", "Reviewed story (references community_submissions)."),
        ("storyTitle", "Not Null", "string", "No", "Title of the reviewed story."),
        ("status", "Not Null", "string", "No", "Review result: approved or rejected."),
        ("adminFeedback", "Optional", "string", "Yes", "Feedback written by the administrator."),
        ("isRead", "Not Null", "boolean", "No", "Whether the contributor has opened the notification."),
        ("readAtMillis", "Not Null", "number", "No", "Date and time the notification was read (0 if unread)."),
        ("createdAtMillis", "Not Null", "number", "No", "Date and time the notification was created (milliseconds)."),
    ], "The CONTRIBUTOR NOTIFICATIONS collection informs contributors when an administrator approves "
       "or rejects their story. A notification is created only when the review status of a story "
       "changes, and it is stored under the contributor's own ID."),

    ("AI NARRATIVES", "ai_narratives", [
        ("id", "PK", "string", "No", "Unique ID of the generated narrative."),
        ("userId", "FK", "string", "No", "Tourist who received the narrative (references users)."),
        ("siteId", "FK", "string", "No", "Heritage site the narrative is about (references heritage_sites)."),
        ("siteName", "Not Null", "string", "No", "Name of the heritage site."),
        ("narrative", "Not Null", "string", "No", "Text of the generated narrative with its citations."),
        ("languageCode", "Not Null", "string", "No", "Language of the narrative, such as en or fil."),
        ("modelName", "Not Null", "string", "No", "AI model that generated the narrative (gemini-3.1-flash-lite)."),
        ("retrievalMode", "Not Null", "string", "No", "How sources were found: vector_rag or site_facts_fallback."),
        ("retrievedContentIds", "FK", "array<string>", "Yes", "IDs of the historical records used (references historical_contents)."),
        ("retrievedSourceTitles", "Optional", "array<string>", "Yes", "Titles and links of the sources cited."),
        ("distanceMeters", "Not Null", "number", "No", "Distance of the tourist from the site when the narrative was generated."),
        ("reviewStatus", "Not Null", "string", "No", "Monitoring status: pending_review, verified, or needs_review."),
        ("adminReviewNote", "Optional", "string", "Yes", "Note written by the administrator when reviewing."),
        ("createdAtMillis", "Not Null", "number", "No", "Date and time the narrative was generated (milliseconds)."),
        ("reviewedAtMillis", "Not Null", "number", "No", "Date and time the narrative was reviewed (0 if not yet reviewed)."),
    ], "The AI NARRATIVES collection keeps every narrative that HeritageBot generated, together with "
       "the historical records and sources it used. This record allows administrators to monitor the "
       "narratives and mark them as verified or needing review."),

    ("USAGE EVENTS", "usage_events", [
        ("id", "PK", "string", "No", "Unique ID of the event."),
        ("userId", "FK", "string", "No", "User who performed the action (references users)."),
        ("userEmail", "Not Null", "string", "No", "Email address of the user."),
        ("eventType", "Not Null", "string", "No", "Action performed: site_view, navigation_start, or dynamic_search."),
        ("siteId", "FK", "string", "Yes", "Heritage site involved, for site events (references heritage_sites)."),
        ("siteName", "Optional", "string", "Yes", "Name of the heritage site, for site events."),
        ("siteLocation", "Optional", "string", "Yes", "Address of the heritage site, for site events."),
        ("isTesting", "Optional", "boolean", "Yes", "Whether the site is a development test location."),
        ("query", "Optional", "string", "Yes", "Text the user searched for, for search events."),
        ("resolvedLocation", "Optional", "string", "Yes", "Place the search was matched to, for search events."),
        ("resultCount", "Optional", "number", "Yes", "Number of results found, for search events."),
        ("createdAtMillis", "Not Null", "number", "No", "Date and time of the event (milliseconds)."),
    ], "The USAGE EVENTS collection records how the application is used, such as which heritage "
       "sites are viewed, when navigation to a site starts, and what places are searched. These "
       "records feed the administrator's analytics summary."),

    ("SYSTEM SETTINGS", "system_settings (document: general)", [
        ("general", "PK", "string", "No", "Fixed document ID of the single settings record."),
        ("enabledLanguageCodes", "Not Null", "array<string>", "No", "Languages available to tourists and contributors."),
        ("notificationsEnabled", "Not Null", "boolean", "No", "Whether system notifications are turned on."),
        ("updatedAtMillis", "Not Null", "number", "No", "Date and time the settings were last saved (milliseconds)."),
        ("updatedByEmail", "Not Null", "string", "No", "Email address of the administrator who saved the settings."),
        ("lastBackupAtMillis", "Optional", "number", "Yes", "Date and time of the latest database backup."),
        ("lastBackupFileName", "Optional", "string", "Yes", "File name of the latest database backup."),
        ("lastBackupRecordCount", "Optional", "number", "Yes", "Number of records in the latest database backup."),
        ("lastBackupByEmail", "Optional", "string", "Yes", "Email address of the administrator who made the backup."),
    ], "The SYSTEM SETTINGS collection holds one document named general with the settings managed by "
       "the administrator: the languages offered in the application, the notification setting, and "
       "information about the latest database backup."),
]
