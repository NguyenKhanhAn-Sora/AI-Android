class TimeAwarenessService {
  static final TimeAwarenessService _instance =
      TimeAwarenessService._internal();

  factory TimeAwarenessService() {
    return _instance;
  }

  TimeAwarenessService._internal();

  String getTimeOfDay() {
    final now = DateTime.now();
    final hour = now.hour;

    if (hour >= 5 && hour < 12) {
      return 'buổi sáng';
    } else if (hour >= 12 && hour < 17) {
      return 'buổi chiều';
    } else if (hour >= 17 && hour < 21) {
      return 'buổi tối';
    } else {
      return 'đêm khuya';
    }
  }

  String getGreeting() {
    final now = DateTime.now();
    final hour = now.hour;
    final dayOfWeek = now.weekday;

    String greeting;

    if (hour >= 5 && hour < 9) {
      greeting = 'Chào buổi sáng! 🌅 Ngủ ngon chứ?';
    } else if (hour >= 9 && hour < 12) {
      greeting = 'Sáng khoẻ! ☀️ Hôm nay thế nào rồi?';
    } else if (hour >= 12 && hour < 14) {
      greeting = 'Trưa rồi! 🍽️ Cậu ăn cơm chưa?';
    } else if (hour >= 14 && hour < 17) {
      greeting = 'Chiều vui vẻ! 😊 Đang làm gì thế?';
    } else if (hour >= 17 && hour < 19) {
      greeting = 'Tối rồi! 🌆 Ngày thế nào?';
    } else if (hour >= 19 && hour < 21) {
      greeting = 'Tối nay lạ quá! 🌙 Cậu làm gì đó?';
    } else {
      greeting = 'Đêm khuya rồi! 😴 Cậu chưa ngủ hả?';
    }

    // Special greeting on weekends
    if (dayOfWeek == DateTime.saturday || dayOfWeek == DateTime.sunday) {
      greeting += ' Cuối tuần vui vẻ! 🎉';
    }

    return greeting;
  }

  String getTimeBasedEmotion() {
    final now = DateTime.now();
    final hour = now.hour;

    if (hour >= 5 && hour < 9) {
      return 'excited'; // Buổi sáng hưng phấn
    } else if (hour >= 12 && hour < 14) {
      return 'happy'; // Trưa vui vẻ
    } else if (hour >= 17 && hour < 19) {
      return 'thinking'; // Chiều suy nghĩ
    } else if (hour >= 21 || hour < 5) {
      return 'sad'; // Đêm buồn, mệt
    } else {
      return 'neutral';
    }
  }

  bool isMorning() {
    final hour = DateTime.now().hour;
    return hour >= 5 && hour < 12;
  }

  bool isAfternoon() {
    final hour = DateTime.now().hour;
    return hour >= 12 && hour < 17;
  }

  bool isEvening() {
    final hour = DateTime.now().hour;
    return hour >= 17 && hour < 21;
  }

  bool isNight() {
    final hour = DateTime.now().hour;
    return hour >= 21 || hour < 5;
  }

  bool isWeekend() {
    final dayOfWeek = DateTime.now().weekday;
    return dayOfWeek == DateTime.saturday || dayOfWeek == DateTime.sunday;
  }

  String getFormattedTime() {
    final now = DateTime.now();
    return '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
  }

  String getFormattedDate() {
    final now = DateTime.now();
    final days = ['Thứ 2', 'Thứ 3', 'Thứ 4', 'Thứ 5', 'Thứ 6', 'Thứ 7', 'Chủ Nhật'];
    final months = [
      'Tháng 1',
      'Tháng 2',
      'Tháng 3',
      'Tháng 4',
      'Tháng 5',
      'Tháng 6',
      'Tháng 7',
      'Tháng 8',
      'Tháng 9',
      'Tháng 10',
      'Tháng 11',
      'Tháng 12'
    ];

    return '${days[now.weekday - 1]}, ngày ${now.day} ${months[now.month - 1]} năm ${now.year}';
  }
}
