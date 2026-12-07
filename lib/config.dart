// Dia chi may chu MatchNhac. Co the dat luc build:
//   flutter build apk --dart-define=API_URL=https://ten-may-chu.onrender.com
// hoac nhap ngay tren man hinh dang nhap (luu trong may).
const String kDefaultApiUrl = String.fromEnvironment('API_URL', defaultValue: '');

// Nhac that: Audius (mien phi, nhac doc lap). Hay ghi ten nghe si khi hien thi.
const String kAudiusBase = 'https://api.audius.co/v1';
const String kAppName = 'MatchNhac';

String audiusStreamUrl(String trackId) =>
    '$kAudiusBase/tracks/$trackId/stream?app_name=$kAppName';
