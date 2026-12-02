import 'package:flutter/material.dart';

/// Bahasa yang didukung aplikasi.
enum AppLanguage {
  id('id', 'ID', 'Indonesia'),
  en('en', 'US', 'English');

  const AppLanguage(this.code, this.country, this.label);
  final String code;
  final String country;
  final String label;

  bool get isEnglish => this == AppLanguage.en;
  Locale get locale => Locale(code, country);

  static AppLanguage parse(String? code) =>
      code?.toLowerCase() == 'en' ? AppLanguage.en : AppLanguage.id;
}

/// Kamus terpusat Bahasa Indonesia & English.
/// Judul buku, isi ulasan pengguna, dan nama aplikasi "Pustakaku" tidak diterjemahkan.
final class AppStrings {
  const AppStrings._(this.lang);

  final AppLanguage lang;
  bool get en => lang.isEnglish;

  static AppStrings of(BuildContext context) {
    final code = Localizations.maybeLocaleOf(context)?.languageCode;
    return AppStrings._(AppLanguage.parse(code));
  }

  static AppStrings forLang(AppLanguage lang) => AppStrings._(lang);

  // ---------- Umum & Error ----------
  String get retry => en ? 'Try again' : 'Coba lagi';
  String get cancel => en ? 'Cancel' : 'Batal';
  String get save => en ? 'Save' : 'Simpan';
  String get close => en ? 'Close' : 'Tutup';
  String get back => en ? 'Back' : 'Kembali';
  String get delete => en ? 'Delete' : 'Hapus';
  String get edit => en ? 'Edit' : 'Ubah';
  String get send => en ? 'Send' : 'Kirim';
  String get search => en ? 'Search' : 'Cari';
  String get somethingWentWrong => en ? 'Something went wrong' : 'Terjadi kesalahan';
  String get justNow => en ? 'just now' : 'baru saja';
  String minutesAgo(int m) => en ? '$m min ago' : '$m menit lalu';
  String hoursAgo(int h) => en ? '$h hr ago' : '$h jam lalu';
  String daysAgo(int d) => en ? '$d days ago' : '$d hari lalu';
  String get sessionLoadFailed => en ? 'Failed to load session' : 'Gagal memuat sesi';
  String get loginFirst => en ? 'Please sign in first.' : 'Silakan login dulu.';

  // ---------- Validasi Form ----------
  String get emailRequired => en ? 'Email is required' : 'Email wajib diisi';
  String get emailInvalid => en ? 'Invalid email format' : 'Format email tidak valid';
  String get passwordRequired => en ? 'Password is required' : 'Kata sandi wajib diisi';
  String get passwordMin => en ? 'Minimum 6 characters' : 'Minimal 6 karakter';
  String fieldRequired(String label) => en ? '$label is required' : '$label wajib diisi';

  // ---------- Navigasi Bawah & Status Akun ----------
  String get navHome => en ? 'Home' : 'Beranda';
  String get navShelf => en ? 'My Shelf' : 'Rak Saya';
  String get navAi => 'Pustaka AI';
  String get navAnnouncements => en ? 'Notices' : 'Pengumuman';
  String get navAdmin => 'Admin';
  String get navProfile => en ? 'Profile' : 'Profil';

  String get suspendedTitle => en ? 'Account Suspended' : 'Akun Ditangguhkan';
  String suspendedMessage(String email) => en
      ? 'Account "$email" has been temporarily suspended by an administrator. '
          'Please contact the librarian if you think this is a mistake.'
      : 'Akun "$email" sementara ditangguhkan oleh admin. '
          'Hubungi pustakawan jika ini adalah kekeliruan.';
  String get signOutAccount => en ? 'Sign Out' : 'Keluar dari Akun';

  // ---------- Login & Register ----------
  String get loginSubtitle => en
      ? 'Discover, save, and explore books with Pustaka AI'
      : 'Cari, simpan, dan jelajahi buku bersama Pustaka AI';
  String get emailLabel => 'Email';
  String get passwordLabel => en ? 'Password' : 'Kata sandi';
  String get forgotPassword => en ? 'Forgot password?' : 'Lupa kata sandi?';
  String get enterValidEmailReset => en
      ? 'Enter a valid email first to reset your password.'
      : 'Masukkan email yang valid dulu untuk reset kata sandi.';
  String resetLinkSent(String email) =>
      en ? 'Reset link sent to $email' : 'Tautan reset dikirim ke $email';
  String get signIn => en ? 'Sign In' : 'Masuk';
  String get demoModeLabel => en ? 'DEMO MODE (local emulator)' : 'MODE DEMO (emulator lokal)';
  String get demoAdmin => en ? 'Demo Admin' : 'Admin demo';
  String get demoUser => en ? 'Demo User' : 'Pengguna demo';
  String get noAccount => en ? "Don't have an account?" : 'Belum punya akun?';
  String get signUp => en ? 'Sign Up' : 'Daftar';
  String get createAccount => en ? 'Create Account' : 'Buat akun';
  String get fullName => en ? 'Full name' : 'Nama lengkap';
  String get nameField => en ? 'Name' : 'Nama';
  String get confirmPassword => en ? 'Confirm password' : 'Ulangi kata sandi';
  String get passwordMismatch => en ? 'Passwords do not match' : 'Kata sandi tidak sama';

  // ---------- Beranda & Kategori ----------
  String get searchBooksTooltip => en ? 'Search books' : 'Cari buku';
  String get closeSearchTooltip => en ? 'Close search' : 'Tutup pencarian';
  String get searchHint => en
      ? 'Search title, author, or ISBN...'
      : 'Cari judul, penulis, atau ISBN...';
  String get clearSearchTooltip => en ? 'Clear search' : 'Hapus pencarian';
  String get searchFailed => en ? 'Search failed' : 'Pencarian gagal';
  String get noResults => en ? 'No results found' : 'Tidak ada hasil';
  String get tryAnotherKeyword => en ? 'Try another keyword.' : 'Coba kata kunci lain.';
  String resultsFor(int total, String query) =>
      en ? '$total results for "$query"' : '$total hasil untuk "$query"';
  String get loadBooksFailed => en ? 'Failed to load books' : 'Gagal memuat buku';
  String get noBooksYet => en ? 'No books yet' : 'Belum ada buku';
  String get pullToRefresh => en
      ? 'Pull down to refresh trending collection.'
      : 'Tarik ke bawah untuk memuat ulang koleksi tren.';

  String get featuredStory => en ? 'Featured Story' : 'Cerita Pilihan';
  String get readNow => en ? 'Read Now' : 'Baca Sekarang';
  String get viewBook => en ? 'View Book' : 'Lihat Buku';
  String byAuthor(String author, int? year) =>
      '${en ? 'By' : 'Karya'} $author${year != null ? ' · $year' : ''}';
  String get unknownAuthor => en ? 'Unknown author' : 'Penulis tidak diketahui';

  String get exploreCollections => en ? 'Explore Collections' : 'Jelajahi Koleksi';
  String get seeMore => en ? 'See more' : 'Selengkapnya';
  String get seeAll => en ? 'See all' : 'Lihat semua';
  String get continueReading => en ? 'Continue Reading' : 'Lanjutkan Membaca';
  String get freeEbook => en ? 'Free E-book' : 'E-book Gratis';
  String get freeTag => en ? 'Free' : 'Gratis';
  String get selectionTag => en ? 'Pick' : 'Pilihan';
  String get sampleChapterLeft =>
      en ? '7 min left in this chapter' : '7 menit tersisa di bab ini';
  String get notStartedReading =>
      en ? 'Tap Read Free to start' : 'Tekan Baca Gratis untuk mulai';
  String lastReadPageSummary(int page, int? total, int percent) => total != null && total > 0
      ? (en
          ? 'Last read: p. $page/$total ($percent%)'
          : 'Terakhir dibaca: Hal. $page/$total ($percent%)')
      : (en ? 'Last read: p. $page ($percent%)' : 'Terakhir dibaca: Hal. $page ($percent%)');
  String lastReadShort(int page, int percent) =>
      en ? 'Last: p. $page · $percent%' : 'Terakhir: Hal. $page · $percent%';
  String continueReadingPage(int page, int percent) => en
      ? 'Continue reading (p. $page · $percent%)'
      : 'Lanjut baca (Hal. $page · $percent%)';

  String get todaysGoal => en ? "Today's Goal" : 'Target Hari Ini';
  String get goalReached => en ? "Today's Goal Reached!" : 'Target Hari Ini Tercapai!';
  String readGoalSubtitle(int goalMin, int elapsedSecs) {
    final m = elapsedSecs ~/ 60;
    final s = elapsedSecs % 60;
    final elapsed = en
        ? (m == 0 ? '$s sec today' : (s == 0 ? '$m min today' : '$m min ${s.toString().padLeft(2, '0')} sec today'))
        : (m == 0 ? '$s detik hari ini' : (s == 0 ? '$m menit hari ini' : '$m mnt ${s.toString().padLeft(2, '0')} dtk hari ini'));
    return en ? 'Read for $goalMin min · $elapsed' : 'Baca selama $goalMin menit · $elapsed';
  }
  String goalUnit(int readMin, int goalMin) =>
      en ? '$readMin / $goalMin min' : '$readMin / $goalMin mnt';

  String get curatedForYou => en ? 'Curated for You' : 'Pilihan untukmu';
  String get recommendedForYou => en ? 'Recommended for You' : 'Rekomendasi untukmu';

  String categoryLabel(String raw) => switch (raw) {
        'Gratis' => en ? 'Free' : 'Gratis',
        'Fiksi' => en ? 'Fiction' : 'Fiksi',
        'Klasik' => en ? 'Classics' : 'Klasik',
        'Bisnis' => en ? 'Business' : 'Bisnis',
        'Psikologi' => en ? 'Psychology' : 'Psikologi',
        'Sejarah' => en ? 'History' : 'Sejarah',
        'Sains' => en ? 'Science' : 'Sains',
        'Fantasi' => en ? 'Fantasy' : 'Fantasi',
        'Romansa' => en ? 'Romance' : 'Romansa',
        _ => raw,
      };

  String collectionTitle(String category) =>
      en ? '$category Collection' : 'Koleksi $category';
  String booksAvailable(int total) =>
      en ? '$total books available' : '$total buku tersedia';
  String get loadCategoryFailed =>
      en ? 'Failed to load category' : 'Gagal memuat kategori';
  String get tryAnotherCategory =>
      en ? 'Try selecting another category above.' : 'Coba pilih kategori lain di atas.';

  // ---------- Book Card & Detail ----------
  String pagesShort(int pages) => en ? '$pages p' : '$pages hlm';
  String get freeToRead => en ? 'Free to read' : 'Gratis dibaca';
  String get saveToShelf => en ? 'Save to shelf' : 'Simpan ke favorit';
  String get removeFromShelf => en ? 'Remove from shelf' : 'Hapus dari favorit';
  String get savedToShelfSnack => en ? 'Saved to My Shelf' : 'Disimpan ke favorit';
  String get removedFromShelfSnack => en ? 'Removed from My Shelf' : 'Dihapus dari favorit';
  String get publishedLabel => en ? 'Published' : 'Terbit';
  String get pagesLabel => en ? 'Pages' : 'Halaman';
  String ratingReviewsLabel(int count) =>
      en ? 'Rating · $count reviews' : 'Rating · $count ulasan';
  String get reviewsLabel => en ? 'Reviews' : 'Ulasan';
  String get savedOnShelf => en ? 'Saved on shelf' : 'Tersimpan di rak';
  String get writeReviewTooltip => en ? 'Write a review' : 'Tulis ulasan';
  String get readFree => en ? 'Read for free' : 'Baca gratis';
  String get publicDomainCaption => en
      ? 'Public domain, read via Internet Archive'
      : 'Domain publik, dibaca lewat Internet Archive';
  String get borrowOpenLibrary => en ? 'Borrow on Open Library' : 'Pinjam di Open Library';
  String get borrowCaption => en
      ? 'Requires an Internet Archive account to borrow'
      : 'Perlu akun Internet Archive untuk meminjam';
  String get noEbookAvailable => en
      ? 'No readable e-book is available for this title yet.'
      : 'Belum ada e-book yang bisa dibaca untuk buku ini.';
  String get cannotOpenBrowser =>
      en ? 'Could not open browser' : 'Browser tidak dapat dibuka';
  String get discussWithAi =>
      en ? 'Discuss with Pustaka AI' : 'Diskusi dengan Pustaka AI';
  String get discussWithAiSub => en
      ? 'Ask about characters, summary, or themes'
      : 'Tanya tokoh, ringkasan, atau tema buku ini';
  String get aboutBook => en ? 'About this book' : 'Tentang buku ini';
  String get showLess => en ? 'Show less' : 'Lebih sedikit';
  String get showMore => en ? 'Read more' : 'Selengkapnya';
  String get readerReviews => en ? 'Reader reviews' : 'Ulasan pembaca';
  String get noReviewsYet => en ? 'No reviews yet' : 'Belum ada ulasan';
  String get beFirstReviewer => en
      ? 'Be the first reader to share your thoughts.'
      : 'Jadilah pembaca pertama yang memberi pendapat.';
  String get reviewBookTitle => en ? 'Review this book' : 'Ulas buku ini';
  String get reviewHint => en
      ? 'What did you think about this book?'
      : 'Bagaimana pendapatmu tentang buku ini?';
  String get submitReview => en ? 'Submit review' : 'Kirim ulasan';
  String get thankYouReview => en
      ? 'Thank you for your review!'
      : 'Terima kasih atas ulasanmu!';
  String get deleteReviewTooltip => en ? 'Delete review' : 'Hapus ulasan';
  String get reviewDeleted => en ? 'Review deleted' : 'Ulasan dihapus';
  String get sendingStatus => en ? 'sending…' : 'mengirim…';

  // ---------- Reader Screen ----------
  String get reloadTooltip => en ? 'Reload' : 'Muat ulang';
  String get openInBrowserTooltip => en ? 'Open in browser' : 'Buka di browser';
  String get bookLoadFailed => en ? 'Failed to load book' : 'Buku gagal dimuat';
  String get checkConnection =>
      en ? 'Check your internet connection, then try again.' : 'Periksa koneksi internet, lalu coba lagi.';

  // ---------- Rak Saya ----------
  String get myShelfTitle => en ? 'My Shelf' : 'Rak Saya';
  String bookCountPill(int count) => en ? '$count books' : '$count buku';
  String get emptyShelfTitle => en ? 'Your shelf is empty' : 'Rak bukumu masih kosong';
  String get emptyShelfMessage => en
      ? 'Tap the bookmark icon on any book page to place it on your wooden shelf. '
          'Synced automatically across your devices.'
      : 'Tekan ikon pembatas buku di halaman buku untuk meletakkannya '
          'di rak kayumu. Tersinkron otomatis di semua perangkatmu.';

  // ---------- Pengumuman ----------
  String get announcementsTitle => en ? 'Announcements' : 'Pengumuman';
  String announcementsSub(bool isAdmin) => isAdmin
      ? (en ? 'Manage news & home banner' : 'Kelola kabar & banner beranda')
      : (en ? 'Latest updates from the librarian' : 'Informasi terbaru dari pustakawan');
  String get createBtn => en ? 'New' : 'Buat';
  String get noAnnouncementsTitle =>
      en ? 'No announcements yet' : 'Belum ada pengumuman';
  String get noAnnouncementsMsg => en
      ? 'Announcements from the admin will appear here and can be pinned to Home.'
      : 'Pengumuman dari admin akan muncul di sini dan dapat disematkan ke beranda.';
  String announcementBannerBadge(String cat) =>
      '${en ? 'Notice' : 'Pengumuman'} · ${announcementCategory(cat)}';
  String announcementCategory(String cat) => switch (cat) {
        'Penting' => en ? 'Important' : 'Penting',
        'Event' => 'Event',
        _ => 'Info',
      };
  String get seeNotices => en ? 'View Notices' : 'Lihat Kabar';
  String get homeBannerChip => en ? 'Home Banner' : 'Banner Beranda';
  String get unpinTooltip =>
      en ? 'Remove from home banner' : 'Lepas dari banner beranda';
  String get pinTooltip =>
      en ? 'Show on home banner' : 'Tampilkan di banner beranda';
  String get unpinnedSnack =>
      en ? 'Removed from home banner' : 'Dilepas dari banner beranda';
  String get pinnedSnack =>
      en ? 'Pinned to home banner' : 'Disematkan ke banner beranda';
  String get deleteAnnouncementTooltip =>
      en ? 'Delete announcement' : 'Hapus pengumuman';
  String get announcementDeleted =>
      en ? 'Announcement deleted' : 'Pengumuman dihapus';
  String get newAnnouncementTitle =>
      en ? 'New announcement' : 'Pengumuman baru';
  String get titleLabel => en ? 'Title' : 'Judul';
  String get bodyLabel => en ? 'Announcement body' : 'Isi pengumuman';
  String get showOnHomeBanner =>
      en ? 'Show on Home Banner' : 'Tampilkan di Banner Beranda';
  String get showOnHomeBannerSub =>
      en ? 'Slideable alongside Featured Story' : 'Bisa di-slide bersama Cerita Pilihan';
  String get titleBodyRequired =>
      en ? 'Title and body are required' : 'Judul dan isi wajib diisi';
  String get announcementSent => en
      ? 'Announcement sent to all users'
      : 'Pengumuman terkirim ke semua pengguna';

  // ---------- Profil & Pengaturan ----------
  String get profileTitle => en ? 'Profile' : 'Profil';
  String get roleAdmin => 'Admin';
  String get roleUser => en ? 'Reader' : 'Pengguna';
  String get booksOnShelfStat => en ? 'Books on Shelf' : 'Buku di Rak Saya';
  String get favoriteBooksStat => en ? 'Favorite Books' : 'Buku Favorit';
  String get readingStreakStat => en ? 'Reading Streak' : 'Streak Baca';
  String get dailyGoalStat => en ? 'Daily Goal' : 'Target Harian';
  String streakDaysText(int days) => en ? '$days days' : '$days hari';
  String minutesShortValue(int min) => en ? '$min min' : '$min mnt';
  String get readingPreferences =>
      en ? 'Reading Preferences' : 'Preferensi Membaca';
  String get dailyReadingGoal =>
      en ? 'Daily Reading Goal' : 'Target Baca Harian';
  String get setDailyGoalTitle =>
      en ? 'Set Daily Reading Goal' : 'Atur Target Baca Harian';
  String get setDailyGoalSub => en
      ? 'Adjust your daily reading target. Changes appear immediately on Home.'
      : 'Sesuaikan target waktu membaca harianmu. Perubahan langsung tampil di beranda.';
  String minutesPerDay(int m) => en ? '$m minutes / day' : '$m menit / hari';
  String get saveGoalBtn => en ? 'Save Goal' : 'Simpan Target';
  String goalUpdatedSnack(int m) =>
      en ? 'Daily goal updated to $m minutes' : 'Target harian diperbarui ke $m menit';
  String get appSettings => en ? 'App Settings' : 'Pengaturan Aplikasi';
  String get languageLabel => en ? 'Language' : 'Bahasa';
  String languageChangedSnack(AppLanguage l) =>
      l.isEnglish ? 'Language switched to English' : 'Bahasa diubah ke Indonesia';
  String get accountInfo => en ? 'Account Information' : 'Informasi Akun';
  String get joinedLabel => en ? 'Joined' : 'Bergabung';
  String get notificationsSection => en ? 'Notifications' : 'Notifikasi';
  String get testLocalNotif =>
      en ? 'Test local notification' : 'Uji notifikasi lokal';
  String get testLocalNotifSub => en
      ? 'Shows a sample notification on this device'
      : 'Menampilkan notifikasi contoh di perangkat ini';
  String get testNotifSent =>
      en ? 'Test notification sent' : 'Notifikasi uji dikirim';
  String get subscribeTopic =>
      en ? 'Subscribe to "announcements" topic' : 'Berlangganan topik "pengumuman"';
  String get subscribeTopicSub => en
      ? 'Receive push notifications when admin posts an announcement'
      : 'Terima push notification saat admin membuat pengumuman';
  String get subscribedSnack =>
      en ? 'Subscribed to announcements topic' : 'Berlangganan topik pengumuman';
  String get copyFcmToken =>
      en ? 'Copy FCM token (for Firebase Console testing)' : 'Salin token FCM (uji Firebase Console)';
  String get fcmTokenTitle => 'FCM Token';
  String get tokenUnavailable =>
      en ? 'Token not available yet' : 'Token belum tersedia';
  String get signOutBtn => en ? 'Sign Out' : 'Keluar';
  String get signOutConfirm => en ? 'Sign out of your account?' : 'Keluar dari akun?';
  String get footerAttribution => en
      ? 'Pustakaku · book data from Open Library (openlibrary.org)'
      : 'Pustakaku · data buku dari Open Library (openlibrary.org)';

  // ---------- Pustaka AI ----------
  String get aiDiscussionTitle => en ? 'AI Discussion' : 'Diskusi AI';
  String get aiSubtitleGeneral =>
      en ? 'Reading & Literacy Assistant' : 'Asisten Rekomendasi & Literasi';
  String get aiBadge => 'Smart';
  List<String> get aiGeneralPrompts => en
      ? const [
          "Today's reading recommendations",
          'Popular fiction books',
          'Tips to build a reading habit',
        ]
      : const [
          'Rekomendasi bacaan hari ini',
          'Buku fiksi populer',
          'Tips bangun kebiasaan baca',
        ];
  List<String> get aiBookPrompts => en
      ? const [
          'Summarize this book',
          'Main themes & message',
          'Who should read this book?',
        ]
      : const [
          'Ringkas inti buku ini',
          'Tema & pesan utamanya',
          'Cocok untuk siapa buku ini?',
        ];
  String aiGreetingGeneral() => en
      ? 'Hello! I am Pustaka AI ✨ Ready to help find book recommendations, summarize topics, or chat about literature. What would you like to read today?'
      : 'Halo! Saya Pustaka AI ✨ Siap membantu mencarikan rekomendasi bacaan, meringkas topik buku, atau menemani diskusi literasimu. Mau cari buku apa hari ini?';
  String aiGreetingBook(String title) => en
      ? 'Hello! I am ready to discuss "$title". What would you like to explore—characters, plot, or key takeaways?'
      : 'Halo! Saya siap berdiskusi tentang "$title". Apa yang ingin kamu bahas? Tokohnya, alurnya, atau pesan utamanya?';
  String aiSystemGeneral() => en
      ? 'You are Pustaka AI, a friendly, smart, modern literary assistant in the PustakaKu app. '
          'Help users discover book recommendations, understand genres, summarize famous books, and build reading habits. '
          'Reply in clear, warm English and avoid excessive markdown asterisks (*).'
      : 'Anda adalah Pustaka AI, asisten literasi digital yang ramah, cerdas, dan modern '
          'di aplikasi PustakaKu. Bantu pengguna mencari rekomendasi buku, memahami genre, '
          'merangkum ide buku terkenal, serta membangun kebiasaan membaca. '
          'Gunakan bahasa Indonesia yang hangat, ringkas, dan hindari tanda bintang (*) berlebihan.';
  String aiSystemBook(String title, String author) => en
      ? 'You are a friendly, insightful literary discussion assistant. '
          'You are discussing the book "$title" by $author. Give informative, engaging answers '
          'and invite critical thinking. Reply in English and avoid excessive markdown asterisks (*).'
      : 'Anda adalah asisten diskusi buku yang ramah dan ahli dalam sastra. '
          'Anda sedang berdiskusi tentang buku berjudul "$title" '
          'oleh $author. Berikan jawaban yang informatif, menarik, '
          'dan ajak pengguna berpikir kritis tentang buku ini. '
          'Gunakan bahasa Indonesia dan hindari tanda bintang (*) berlebihan.';
  String get aiInputHint =>
      en ? 'Message Pustaka AI...' : 'Tulis pesan untuk Pustaka AI...';
  String get aiInputMissingKey =>
      en ? 'Set GEMINI_API_KEY to start chatting...' : 'Atur GEMINI_API_KEY untuk mulai chat...';
  String get aiMissingKeySnack => en
      ? 'Gemini API key is not configured yet.'
      : 'API key Gemini belum diatur.';
  String get aiOpenCloudBtn =>
      en ? 'Enable API in Google Cloud' : 'Aktifkan API di Google Cloud';
  String get aiOpenStudioBtn =>
      en ? 'Open Google AI Studio' : 'Buka Google AI Studio';
  String get aiDisabledError => en
      ? 'Vertex AI on the Google Cloud project for this key is not enabled yet. Enable it below (wait 2–5 minutes), or use a free Google AI Studio key (AIza...).'
      : 'Layanan Vertex AI pada proyek Google Cloud untuk kunci ini belum diaktifkan. Aktifkan lewat tombol di bawah (lalu tunggu 2–5 menit), atau gunakan kunci gratis dari Google AI Studio (AIza...).';
  String get aiInvalidKeyError => en
      ? 'Invalid API key for Gemini services. Create a free key from Google AI Studio (starts with AIza...).'
      : 'API key tidak valid untuk layanan Gemini. Buat kunci gratis dari Google AI Studio (berawalan AIza...).';
  String aiConnectError(String detail) => en
      ? 'Failed to reach Pustaka AI: $detail'
      : 'Gagal terhubung ke Pustaka AI: $detail';
  String get aiAllBusy => en
      ? 'All AI models are currently busy. Please try again shortly.'
      : 'Semua model AI sedang sibuk. Coba lagi sebentar.';
  String get aiCantOpenLink =>
      en ? 'Could not open link' : 'Tautan tidak dapat dibuka';

  // ---------- Panel Admin ----------
  String get adminPanelTitle => en ? 'Admin Panel' : 'Panel Admin';
  String get adminPanelSub => en
      ? 'Statistics, content curation, and community moderation'
      : 'Statistik, kurasi konten, dan moderasi komunitas';
  String get adminTabStats => en ? 'Statistics' : 'Statistik';
  String get adminTabCurate => en ? 'Curate' : 'Kurasi';
  String get adminTabReviews => en ? 'Reviews' : 'Ulasan';
  String get adminTabUsers => en ? 'Users' : 'Pengguna';
  String get totalUsers => en ? 'Total Users' : 'Total Pengguna';
  String get activeToday => en ? 'Active Today' : 'Aktif Hari Ini';
  String get savedBooks => en ? 'Saved Books' : 'Buku Tersimpan';
  String get totalReviews => en ? 'Total Reviews' : 'Total Ulasan';
  String get popularBooksStats =>
      en ? 'Most Popular Books' : 'Statistik Buku Terpopuler';
  String get noPopularBooksYet => en
      ? 'No saved books or community reviews yet.'
      : 'Belum ada data buku tersimpan atau ulasan dari pengguna.';
  String bookStatLine(int saves, int reviews, double? avg) => en
      ? '$saves saved · $reviews reviews${avg != null ? ' · ★ ${avg.toStringAsFixed(1)}' : ''}'
      : '$saves disimpan · $reviews ulasan${avg != null ? ' · ★ ${avg.toStringAsFixed(1)}' : ''}';
  String get mostActiveUsers =>
      en ? 'Most Active Readers' : 'Akun Pengguna Paling Aktif';
  String get noRegisteredUsers =>
      en ? 'No registered users yet.' : 'Belum ada pengguna terdaftar.';
  String minsReadToday(int m) =>
      en ? '$m min today' : '$m mnt hari ini';
  String streakAndShelf(int streak, int shelf) => en
      ? 'Streak ${streak}d · $shelf shelf'
      : 'Streak $streak hr · $shelf rak';

  String get activeFeaturedStory =>
      en ? 'Active Featured Story' : 'Cerita Pilihan Aktif';
  String get autoFeaturedHint => en
      ? 'Currently selected automatically from trending books. Search below to pin a manual Featured Story.'
      : 'Saat ini dipilih otomatis dari buku tren. Cari buku di bawah untuk menetapkan Cerita Pilihan manual.';
  String get resetToAuto => en ? 'Reset to automatic' : 'Reset ke otomatis';
  String get featuredResetSnack => en
      ? 'Featured Story reset to automatic'
      : 'Cerita Pilihan dikembalikan ke otomatis';
  String editorPicksTitle(int count) =>
      en ? 'Editor Picks ($count/6)' : 'Pilihan Editor ($count/6)';
  String get removeEditorPickTooltip =>
      en ? 'Remove from Editor Picks' : 'Hapus dari Pilihan Editor';
  String get searchBooksToCurate =>
      en ? 'Search Books to Curate' : 'Cari Buku untuk Dikurasi';
  String get searchTitleOrAuthorHint =>
      en ? 'Book title or author...' : 'Judul atau penulis buku...';
  String get setFeaturedBtn =>
      en ? 'Set Featured Story' : 'Jadikan Cerita Pilihan';
  String get librarianNoteLabel =>
      en ? 'Short librarian note (optional)' : 'Catatan singkat pustakawan (opsional)';
  String get librarianNoteHint =>
      en ? "Example: This week's top pick" : 'Contoh: Pilihan terbaik minggu ini';
  String featuredSavedSnack(String title) => en
      ? '"$title" set as Featured Story'
      : '"$title" menjadi Cerita Pilihan';
  String get editorPickAdded =>
      en ? 'Added to Editor Picks' : 'Ditambahkan ke Pilihan Editor';
  String get editorPickRemoved =>
      en ? 'Removed from Editor Picks' : 'Dihapus dari Pilihan Editor';
  String get removeEditorBtn => en ? 'Remove Editor' : 'Hapus Editor';
  String get addEditorBtn => en ? '+ Editor Pick' : '+ Pilihan Editor';

  String allReviewsFilter(int n) => en ? 'All ($n)' : 'Semua ($n)';
  String get lowRatingFilter => en ? 'Rating ≤ 2 ★' : 'Rating ≤ 2 ★';
  String get noMatchingReviews =>
      en ? 'No reviews match this filter.' : 'Belum ada ulasan yang cocok dengan filter ini.';

  String get searchUserHint =>
      en ? 'Search user name or email...' : 'Cari nama atau email pengguna...';
  String get userNotFound => en ? 'User not found' : 'Pengguna tidak ditemukan';
  String get tryAnotherUserKeyword =>
      en ? 'Try another name or email keyword.' : 'Coba kata kunci nama atau email lain.';
  String get suspendedBadge => en ? 'Suspended' : 'Ditangguhkan';
  String userActivityLine(int mins, int shelfCount) => en
      ? '$mins min read · $shelfCount on shelf'
      : '$mins mnt baca · $shelfCount buku di rak';
  String get youBadge => en ? 'You' : 'Anda';
  String get activateBtn => en ? 'Activate' : 'Aktifkan';
  String get suspendBtn => 'Suspend';
  String userSuspendedSnack(String name, bool suspended) => suspended
      ? (en ? '$name has been suspended' : '$name ditangguhkan')
      : (en ? '$name has been reactivated' : '$name diaktifkan kembali');
}
