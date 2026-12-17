/// Kho từ và câu tập đọc.
library;

typedef PictureWord = ({String picture, String word});

/// Từ có hình minh hoạ. Chỉ dùng emoji có từ Android 8 trở về trước, và tránh những từ gọi khác nhau
/// giữa các miền (lợn/heo, ngô/bắp) vì bé nhìn hình để chọn từ.
const pictureWords = <PictureWord>[
  (picture: '🐱', word: 'con mèo'),
  (picture: '🐶', word: 'con chó'),
  (picture: '🐔', word: 'con gà'),
  (picture: '🐟', word: 'con cá'),
  (picture: '🐮', word: 'con bò'),
  (picture: '🐘', word: 'con voi'),
  (picture: '🐒', word: 'con khỉ'),
  (picture: '🐸', word: 'con ếch'),
  (picture: '🦋', word: 'con bướm'),
  (picture: '🐝', word: 'con ong'),
  (picture: '🐜', word: 'con kiến'),
  (picture: '🐢', word: 'con rùa'),
  (picture: '🐍', word: 'con rắn'),
  (picture: '🦀', word: 'con cua'),
  (picture: '🦆', word: 'con vịt'),
  (picture: '🐴', word: 'con ngựa'),
  (picture: '🐭', word: 'con chuột'),
  (picture: '🐰', word: 'con thỏ'),
  (picture: '🍌', word: 'quả chuối'),
  (picture: '🍊', word: 'quả cam'),
  (picture: '🍇', word: 'quả nho'),
  (picture: '🍎', word: 'quả táo'),
  (picture: '🍉', word: 'dưa hấu'),
  (picture: '🥕', word: 'cà rốt'),
  (picture: '🥚', word: 'quả trứng'),
  (picture: '🍚', word: 'bát cơm'),
  (picture: '🏠', word: 'ngôi nhà'),
  (picture: '🚗', word: 'ô tô'),
  (picture: '🚲', word: 'xe đạp'),
  (picture: '✈️', word: 'máy bay'),
  (picture: '✏️', word: 'bút chì'),
  (picture: '☀️', word: 'mặt trời'),
  (picture: '🌙', word: 'mặt trăng'),
  (picture: '⭐', word: 'ngôi sao'),
  (picture: '🌸', word: 'bông hoa'),
  (picture: '🎈', word: 'bóng bay'),
  (picture: '⏰', word: 'đồng hồ'),
  (picture: '🔑', word: 'chìa khóa'),
];

/// Cụm từ ngắn cho lớp 1.
const phrases = [
  'bé đi học', 'mẹ nấu cơm', 'bố đọc báo', 'bà kể chuyện', 'ông tưới cây', //
  'em vẽ tranh', 'chị hát hay', 'gió thổi nhẹ', 'trời nắng to', 'mưa rơi rồi',
  'cá bơi lội', 'chim hót vang', 'mèo bắt chuột', 'gà gáy sáng', 'hoa nở đẹp',
  'lá rụng nhiều', 'bé ăn ngoan', 'em rửa tay', 'bạn đá bóng', 'cô dạy múa',
];

/// Câu ngắn cho lớp 2.
const shortSentences = [
  'Mẹ nấu cơm cho cả nhà.',
  'Em giúp bà tưới cây.',
  'Con mèo nằm ngủ bên cửa sổ.',
  'Bạn Lan có chiếc cặp màu xanh.',
  'Sáng nay trời mưa rất to.',
  'Bố đưa em đến trường.',
  'Cô giáo kể chuyện rất hay.',
  'Đàn cá bơi trong hồ nước.',
  'Em rửa tay trước khi ăn cơm.',
  'Chim hót líu lo trên cành cây.',
  'Ông trồng cây cam sau vườn.',
  'Em đánh răng trước khi đi ngủ.',
  'Trăng sáng trên mái nhà.',
  'Chúng em chơi nhảy dây ở sân trường.',
];

/// Câu dài hơn cho lớp 3.
const longSentences = [
  'Buổi sáng, sương mù phủ trắng cánh đồng làng em.',
  'Em chăm chỉ đọc sách vào mỗi buổi tối trước khi ngủ.',
  'Những bông hoa phượng nở đỏ rực báo hiệu mùa hè đến.',
  'Trên đường đi học về, em gặp một chú chó con rất dễ thương.',
  'Bà ngoại thường kể cho em nghe chuyện ngày xưa.',
  'Dòng sông quê em uốn quanh những ruộng lúa xanh mướt.',
  'Cả lớp cùng nhau dọn vệ sinh sân trường sạch sẽ.',
  'Khi qua đường, em nhớ nhìn đèn tín hiệu và nắm tay người lớn.',
  'Mùa thu, lá vàng rơi đầy trên con đường nhỏ.',
  'Em tiết kiệm nước bằng cách khóa vòi khi không dùng.',
  'Đêm trung thu, chúng em rước đèn ông sao khắp xóm.',
  'Bác nông dân thức dậy từ sớm để ra đồng gặt lúa.',
];
