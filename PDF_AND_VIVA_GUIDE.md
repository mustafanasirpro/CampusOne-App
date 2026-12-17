# CampusOne V5 — PDF and Viva Guide

## PDF notes in simple words

1. **Pick**: `file_selector` opens Android's file picker (`openFile`). It is the package used in your original project.
2. **Copy**: `PostDocuments.savePdf()` copies the selected PDF bytes into app-private storage.
3. **Store**: SQLite's `posts.pdf_path` and `posts.pdf_name` remember the file path and display name.
4. **Display**: When a user taps the PDF card, `LocalPdfScreen` uses the original project's `pdfrx` PDF viewer to read the PDF inside CampusOne.
5. **Protect**: Files are local. A different account on the **same phone** sees the note, but another phone cannot access it.

## Main sections and workflows

| Section | Uploads | Example workflow |
|---|---|---|
| Questions / Discussions | Photo/screenshot | Ask > answer/reply with photo > mark solved |
| Lost & Found | Photo | Report > comment > mark recovered |
| Marketplace | Photo | Sell/list > express interest > mark sold |
| Notes | Photo and PDF | Publish > others can view PDF/bookmark/comment |
| Events | Photo | Publish > RSVP > mark complete |
| Internships | Photo | Post > save to shortlist > mark filled |
| Timetable | No attachment | Add subjects/classes > delete classes |

## Source files to explain

- `lib/main.dart` — app startup
- `lib/database_helper.dart` — SQLite database, tables and queries
- `lib/screens/post_form_screen.dart` — shared form and image/PDF selection
- `lib/post_images.dart` — save and display images
- `lib/post_documents.dart` — save and display PDF files
- `lib/screens/post_list_screen.dart` — feed
- `lib/screens/post_detail_screen.dart` — answers, replies, attachments and statuses

## Viva answer

> CampusOne solves campus problems through structured posts and responses. It uses a local SQLite database for records. When a student uploads a photo or PDF, the app saves the file in private storage and stores its path in the database. Other accounts on the same phone can view and respond to these posts. Device posts are local. With Firebase configured, the personal timetable is shared across devices signed in to the same Firebase account.

## Before presenting

Confirm `flutter analyze`, build/install and test Notes > PDF selection/viewing, Lost & Found > image, Q&A > reply image, and user-switching on your own Android phone. Keep the previous working ZIP as a backup.
