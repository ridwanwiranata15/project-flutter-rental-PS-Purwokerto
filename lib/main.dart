import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  initializeDateFormatting('id_ID', null).then((_) {
    runApp(const PSRentalApp());
  });
}

class PSRentalApp extends StatelessWidget {
  const PSRentalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Thinker Purwokerto',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6C63FF),
          primary: const Color(0xFF6C63FF),
          secondary: const Color(0xFF36D1DC),
          surface: const Color(0xFF121212),
          onSurface: Colors.white,
          brightness: Brightness.dark,
        ),
        fontFamily: 'Poppins',
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1E1E1E),
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF6C63FF),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFF2A2A2A),
          elevation: 5,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      debugShowCheckedModeBanner: false,
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with SingleTickerProviderStateMixin {
  final bool _isLoggedIn = false;
  String _username = '';
  int _remainingTime = 120; // waktu dalam menit
  DateTime _sessionEndTime = DateTime.now().add(const Duration(minutes: 120));
  final List<PSConsole> _availableConsoles = [
    PSConsole(name: 'PS5 Digital Edition', status: 'Tersedia', gameCount: 45),
    PSConsole(name: 'PS5 Disc Edition', status: 'Sedang Digunakan', gameCount: 50),
    PSConsole(name: 'PS4 Pro', status: 'Tersedia', gameCount: 38),
    PSConsole(name: 'PS4 Slim', status: 'Maintenance', gameCount: 35),
    PSConsole(name: 'PS5 Pro', status: 'Tersedia', gameCount: 55),
  ];

  Timer? _timeCheckTimer;
  Timer? _countdownTimer;
  bool _showTimeWarning = false;
  bool _showTimeCritical = false;
  bool _showTimeExpired = false;
  int _countdownSeconds = 10;
  late Stream<DateTime> _timeStream;
  bool _isTVOff = false;
  bool _isTVShuttingDown = false;
  double _tvOpacity = 1.0;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  bool _isScreenBlack = false;

  // Variabel baru untuk pause waktu
  bool _isTimePaused = false;
  int _pausedTimeRemaining = 0;
  DateTime? _pauseStartTime;
  int _totalPausedTime = 0; // Total waktu yang sudah di-pause dalam detik

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    _timeStream = Stream<DateTime>.periodic(
      const Duration(seconds: 1),
          (i) => DateTime.now(),
    );

    _animationController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );

    _startTimeCheckTimer();
  }

  @override
  void dispose() {
    _timeCheckTimer?.cancel();
    _countdownTimer?.cancel();
    _animationController.dispose();
    super.dispose();
  }

  void _startTimeCheckTimer() {
    _timeCheckTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!_isTimePaused && _remainingTime > 0) {
        setState(() {
          _remainingTime--;
        });
      }

      if (_remainingTime <= 0 && !_showTimeExpired) {
        setState(() {
          _showTimeExpired = true;
          _remainingTime = 0;
        });
        _showTimeExpiredPopup();
      } else if (_remainingTime <= 5 && !_showTimeCritical && !_isTimePaused) {
        setState(() {
          _showTimeCritical = true;
          _showTimeWarning = true;
        });
        _showCriticalTimePopup();
      } else if (_remainingTime <= 15 && !_showTimeWarning && !_isTimePaused) {
        setState(() {
          _showTimeWarning = true;
        });
        _showWarningTimePopup();
      }
    });
  }

  // Fungsi untuk pause waktu
  void _togglePauseTime() {
    if (_remainingTime <= 0) return;

    setState(() {
      if (!_isTimePaused) {
        // Pause waktu
        _isTimePaused = true;
        _pausedTimeRemaining = _remainingTime;
        _pauseStartTime = DateTime.now();

        // Tampilkan snackbar
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('⏸️ Waktu di-pause'),
            backgroundColor: const Color(0xFFFF9800),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      } else {
        // Resume waktu
        _isTimePaused = false;

        // Hitung berapa lama waktu di-pause
        if (_pauseStartTime != null) {
          final pauseDuration = DateTime.now().difference(_pauseStartTime!);
          _totalPausedTime += pauseDuration.inSeconds;

          // Update waktu sisa (tidak berkurang selama pause)
          _remainingTime = _pausedTimeRemaining;

          // Update waktu berakhir
          _sessionEndTime = _sessionEndTime.add(pauseDuration);
        }

        // Tampilkan snackbar
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('▶️ Waktu dilanjutkan\nSisa: ${_remainingTime ~/ 60} Jam ${_remainingTime % 60} Menit'),
            backgroundColor: const Color(0xFF00C853),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    });
  }

  // Popup untuk konfirmasi pause
  void _showPauseConfirmationPopup() {
    if (_remainingTime <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ Waktu sudah habis, tidak bisa di-pause'),
          backgroundColor: Color(0xFFF44336),
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF2A2A2A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            _isTimePaused ? 'Lanjutkan Waktu?' : 'Pause Waktu?',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _isTimePaused
                    ? 'Waktu saat ini dalam kondisi pause. Lanjutkan waktu main?'
                    : 'Anda akan meng-pause waktu main. Waktu tidak akan berkurang selama pause.',
                style: TextStyle(
                  color: Colors.grey.shade300,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF3A3A3A),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sisa Waktu',
                          style: TextStyle(
                            color: Colors.grey.shade400,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          '${_remainingTime ~/ 60} Jam ${_remainingTime % 60} Menit',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'Status',
                          style: TextStyle(
                            color: Colors.grey.shade400,
                            fontSize: 12,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _isTimePaused ? const Color(0xFFFF9800) : const Color(0xFF00C853),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _isTimePaused ? 'PAUSED' : 'RUNNING',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text(
                'BATAL',
                style: TextStyle(color: Colors.grey),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _togglePauseTime();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _isTimePaused ? const Color(0xFF00C853) : const Color(0xFFFF9800),
              ),
              child: Text(
                _isTimePaused ? 'LANJUTKAN' : 'PAUSE',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showWarningTimePopup() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return TimeWarningPopup(
          title: 'WAKTU HAMPIR HABIS! ⏰',
          message: 'Sisa waktu main Anda tinggal 15 menit lagi.',
          timeLeft: _remainingTime,
          color: const Color(0xFFFF9800),
          icon: Icons.timer,
          showAddTimeButton: true,
          showPauseButton: true,
          isPaused: _isTimePaused,
          onAddTime: () {
            Navigator.of(context).pop();
            _showQRCodePopup();
          },
          onPauseTime: _togglePauseTime,
        );
      },
    );
  }

  void _showCriticalTimePopup() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return TimeWarningPopup(
          title: 'WAKTU KRITIS! ⚠️',
          message: 'Sisa waktu main Anda tinggal 5 menit lagi!\nSegera tambah waktu atau selesaikan permainan.',
          timeLeft: _remainingTime,
          color: const Color(0xFFF44336),
          icon: Icons.warning,
          showAddTimeButton: true,
          showPauseButton: true,
          isPaused: _isTimePaused,
          onAddTime: () {
            Navigator.of(context).pop();
            _showQRCodePopup();
          },
          onPauseTime: _togglePauseTime,
        );
      },
    );
  }

  void _showTimeExpiredPopup() {
    _countdownSeconds = 10;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        Timer? popupCountdownTimer;

        return StatefulBuilder(
          builder: (context, setState) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (popupCountdownTimer == null) {
                popupCountdownTimer = Timer.periodic(
                  const Duration(seconds: 1),
                      (timer) {
                    if (_countdownSeconds > 0) {
                      setState(() {
                        _countdownSeconds--;
                      });
                    } else {
                      timer.cancel();
                      Navigator.of(context).pop();
                      _simulateTVShutdown();
                    }
                  },
                );
              }
            });

            return WillPopScope(
              onWillPop: () async => false,
              child: TimeWarningPopup(
                title: 'WAKTU HABIS! ⏸️',
                message: 'Waktu main Anda telah habis.\nTV akan otomatis dimatikan dalam:',
                timeLeft: 0,
                countdownSeconds: _countdownSeconds,
                color: const Color(0xFFD32F2F),
                icon: Icons.error,
                showAddTimeButton: true,
                showPauseButton: false,
                isPaused: false,
                onAddTime: () {
                  popupCountdownTimer?.cancel();
                  _countdownTimer?.cancel();
                  Navigator.of(context).pop();
                  _showQRCodePopup();
                },
                onPauseTime: () {},
              ),
            );
          },
        );
      },
    );
  }

  void _simulateTVShutdown() {
    setState(() {
      _isTVShuttingDown = true;
    });

    Future.delayed(const Duration(milliseconds: 500), () {
      _animationController.forward();
    });

    _animationController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() {
          _isTVOff = true;
          _isTVShuttingDown = false;
          _isScreenBlack = true;
        });

        Future.delayed(const Duration(seconds: 5), () {
          _resetTV();
        });
      }
    });
  }

  void _resetTV() {
    _animationController.reset();
    setState(() {
      _isTVOff = false;
      _isScreenBlack = false;
      _tvOpacity = 1.0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: Stack(
        children: [
          if (!_isScreenBlack)
            AnimatedBuilder(
              animation: _fadeAnimation,
              builder: (context, child) {
                return Opacity(
                  opacity: _isTVShuttingDown ? _fadeAnimation.value : 1.0,
                  child: SafeArea(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          _buildHeader(),
                          _buildCurrentTime(),
                          _buildRemainingTime(),
                          _buildAvailableConsoles(),
                          _buildActionButtons(), // Sudah ada tombol pause di sini
                          const SizedBox(height: 20),
                          _buildFooter(),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),

          if (_isTVOff || _isScreenBlack)
            Container(
              color: Colors.black,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(seconds: 2),
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: Colors.black,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.grey.shade800,
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.shade900.withOpacity(0.5),
                            blurRadius: 20,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.tv_off,
                          size: 50,
                          color: Color(0xFF333333),
                        ),
                      ),
                    ),

                    const SizedBox(height: 30),

                    Text(
                      'TV DIMATIKAN',
                      style: TextStyle(
                        fontSize: 32,
                        color: Colors.grey.shade700,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2,
                      ),
                    ),

                    const SizedBox(height: 15),

                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 40),
                      child: Text(
                        'Waktu main telah habis\nSilakan hubungi staff untuk menyalakan kembali',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey.shade600,
                          height: 1.5,
                        ),
                      ),
                    ),

                    const SizedBox(height: 30),

                    if (_isScreenBlack)
                      ElevatedButton(
                        onPressed: _resetTV,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF6C63FF),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 30,
                            vertical: 15,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'NYALAKAN TV KEMBALI (DEMO)',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

          if (_isTVShuttingDown)
            Center(
              child: AnimatedBuilder(
                animation: _fadeAnimation,
                builder: (context, child) {
                  return Container(
                    width: MediaQuery.of(context).size.width * _fadeAnimation.value,
                    height: MediaQuery.of(context).size.height * _fadeAnimation.value,
                    decoration: BoxDecoration(
                      color: Colors.black,
                      borderRadius: BorderRadius.circular(
                        1000 * (1 - _fadeAnimation.value),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Thinker Purwokerto',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Gaming Experience Elevated',
                style: TextStyle(
                  color: Colors.grey.shade400,
                  fontSize: 12,
                ),
              ),
            ],
          ),

          GestureDetector(
            onTap: () => _showLoginPopup(),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade800),
              ),
              child: _isLoggedIn
                  ? Row(
                children: [
                  const Icon(Icons.person, color: Color(0xFF6C63FF)),
                  const SizedBox(width: 8),
                  Text(
                    _username,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              )
                  : const Row(
                children: [
                  Icon(Icons.login, color: Color(0xFF6C63FF)),
                  SizedBox(width: 8),
                  Text(
                    'Login',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentTime() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Theme.of(context).colorScheme.surface,
            const Color(0xFF252525),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'WAKTU SAAT INI',
                  style: TextStyle(
                    color: Colors.grey.shade400,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                StreamBuilder<DateTime>(
                  stream: _timeStream,
                  builder: (context, snapshot) {
                    String formattedTime = DateFormat('HH:mm:ss')
                        .format(snapshot.data ?? DateTime.now());
                    String formattedDate = DateFormat(
                      'EEEE, dd MMMM yyyy',
                      'id_ID',
                    ).format(snapshot.data ?? DateTime.now());
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          formattedTime,
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          formattedDate,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade400,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Color.fromRGBO(108, 99, 255, 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Color.fromRGBO(108, 99, 255, 0.3),
              ),
            ),
            child: Icon(
              Icons.access_time_filled,
              color: Theme.of(context).colorScheme.primary,
              size: 36,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRemainingTime() {
    Color timeColor;
    if (_remainingTime <= 5) {
      timeColor = const Color(0xFFF44336);
    } else if (_remainingTime <= 15) {
      timeColor = const Color(0xFFFF9800);
    } else {
      timeColor = const Color(0xFF36D1DC);
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            timeColor,
            Color.fromRGBO(timeColor.red, timeColor.green, timeColor.blue, 0.7),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Color.fromRGBO(
                timeColor.red, timeColor.green, timeColor.blue, 0.4),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'SISA WAKTU MAIN',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (_isTimePaused)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF9800),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'PAUSED',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _remainingTime > 0
                      ? '${_remainingTime ~/ 60} Jam ${_remainingTime % 60} Menit'
                      : 'WAKTU HABIS',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _remainingTime > 0
                      ? 'Berakhir: ${DateFormat('HH:mm').format(_sessionEndTime)}'
                      : 'Tambahkan waktu untuk melanjutkan',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withOpacity(0.9),
                  ),
                ),
                if (_isTimePaused)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      '⏸️ Waktu dijeda • ${_totalPausedTime ~/ 60}m ${_totalPausedTime % 60}s total pause',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _isTimePaused ? Icons.pause :
              (_remainingTime <= 5 ? Icons.warning : Icons.timer),
              color: Colors.white,
              size: 32,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvailableConsoles() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,

          ),

        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () => _showQRCodePopup(),
              icon: const Icon(Icons.qr_code_scanner, size: 22),
              label: const Text('TAMBAH WAKTU'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 18),
                backgroundColor: const Color(0xFF6C63FF),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Tombol Pause/Resume
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              onPressed: _showPauseConfirmationPopup,
              icon: Icon(
                _isTimePaused ? Icons.play_arrow : Icons.pause,
                color: _isTimePaused ? const Color(0xFF00C853) : const Color(0xFFFF9800),
                size: 28,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              onPressed: () {
                _showStaffPopup();
              },
              icon: const Icon(
                Icons.support_agent,
                color: Color(0xFF36D1DC),
                size: 28,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),

    );
  }

  Widget _buildFooterButton(IconData icon, String label, bool isActive) {
    return Column(
      children: [
        Icon(
          icon,
          color: isActive
              ? Theme.of(context).colorScheme.primary
              : Colors.grey.shade600,
          size: 24,
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: isActive
                ? Theme.of(context).colorScheme.primary
                : Colors.grey.shade600,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Tersedia':
        return const Color(0xFF00C853);
      case 'Sedang Digunakan':
        return const Color(0xFFFF9800);
      case 'Maintenance':
        return const Color(0xFFF44336);
      default:
        return Colors.grey;
    }
  }

  void _showLoginPopup() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: const Color(0xFF2A2A2A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: SingleChildScrollView(
            child: Container(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Login ke Akun Anda',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Masukkan kredensial untuk mengakses fitur lengkap',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: const Color(0xFF3A3A3A),
                      hintText: 'Username atau Email',
                      hintStyle: TextStyle(color: Colors.grey.shade500),
                      prefixIcon: const Icon(
                          Icons.person, color: Color(0xFF6C63FF)),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          vertical: 16, horizontal: 16),
                    ),
                    style: const TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    obscureText: true,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: const Color(0xFF3A3A3A),
                      hintText: 'Password',
                      hintStyle: TextStyle(color: Colors.grey.shade500),
                      prefixIcon: const Icon(Icons.lock, color: Color(0xFF6C63FF)),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          vertical: 16, horizontal: 16),
                    ),
                    style: const TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {},
                      child: const Text(
                        'Lupa Password?',
                        style: TextStyle(
                          color: Color(0xFF36D1DC),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _username = 'GamerPro123';
                      });
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Text('Login berhasil!'),
                          backgroundColor: const Color(0xFF00C853),
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'LOGIN',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Divider(
                          color: Colors.grey.shade700,
                          thickness: 1,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          'atau lanjut dengan',
                          style: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Divider(
                          color: Colors.grey.shade700,
                          thickness: 1,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.qr_code_scanner),
                    label: const Text('Scan QR Code untuk Login'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFF6C63FF)),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                    child: const Text(
                      'Lewati, lanjut sebagai tamu',
                      style: TextStyle(
                        color: Colors.grey,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showQRCodePopup() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: const Color(0xFF2A2A2A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: SingleChildScrollView(
            child: Container(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Tambah Waktu Main',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Scan QR code untuk menambah waktu bermain',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: QrImageView(
                      data:
                      'psrental://addtime/${DateTime.now().millisecondsSinceEpoch}',
                      version: QrVersions.auto,
                      size: 200,
                      backgroundColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Waktu Saat Ini',
                            style: TextStyle(
                              color: Colors.grey.shade400,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _remainingTime > 0
                                ? '${_remainingTime ~/ 60} Jam ${_remainingTime % 60} Menit'
                                : 'WAKTU HABIS',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Tambahan',
                            style: TextStyle(
                              color: Colors.grey.shade400,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            '+ 60 Menit',
                            style: TextStyle(
                              color: Color(0xFF00C853),
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.grey),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text('BATAL'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _remainingTime += 60;
                              _sessionEndTime =
                                  _sessionEndTime.add(const Duration(minutes: 60));
                              _showTimeWarning = false;
                              _showTimeCritical = false;
                              _showTimeExpired = false;
                              _isTimePaused = false; // Otomatis resume saat tambah waktu
                            });
                            Navigator.of(context).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: const Text('Waktu berhasil ditambah 60 menit!'),
                                backgroundColor: const Color(0xFF00C853),
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text('KONFIRMASI'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () {},
                    child: const Text(
                      'Pilih paket waktu lainnya',
                      style: TextStyle(
                        color: Color(0xFF36D1DC),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showStaffPopup() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: const Color(0xFF2A2A2A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: SingleChildScrollView(
            child: Container(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: const Color(0xFF36D1DC),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.support_agent,
                      color: Colors.white,
                      size: 40,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Butuh Bantuan?',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Staff kami siap membantu Anda',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildStaffActionButton(Icons.call, 'Telepon', Colors.green),
                      const SizedBox(width: 16),
                      _buildStaffActionButton(Icons.message, 'Chat', Colors.blue),
                      const SizedBox(width: 16),
                      _buildStaffActionButton(
                          Icons.notifications, 'Panggil', Colors.orange),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Divider(color: Colors.grey.shade700),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: Color(0xFF3A3A3A),
                        child: Icon(Icons.person, color: Colors.white),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Staff Terdekat',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Budi - Siap membantu di area PS5',
                              style: TextStyle(
                                color: Colors.grey.shade400,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.verified, color: Color(0xFF6C63FF), size: 20),
                    ],
                  ),
                  const SizedBox(height: 24),
                  OutlinedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.grey),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 32, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('TUTUP'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStaffActionButton(IconData icon, String label, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Color.fromRGBO(color.red, color.green, color.blue, 0.1),
            shape: BoxShape.circle,
            border: Border.all(
                color: Color.fromRGBO(color.red, color.green, color.blue, 0.3)),
          ),
          child: Icon(
            icon,
            color: color,
            size: 28,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class TimeWarningPopup extends StatelessWidget {
  final String title;
  final String message;
  final int timeLeft;
  final int? countdownSeconds;
  final Color color;
  final IconData icon;
  final bool showAddTimeButton;
  final bool showPauseButton;
  final bool isPaused;
  final VoidCallback? onAddTime;
  final VoidCallback? onPauseTime;
  final VoidCallback? onDismiss;

  const TimeWarningPopup({
    super.key,
    required this.title,
    required this.message,
    required this.timeLeft,
    this.countdownSeconds,
    required this.color,
    required this.icon,
    this.showAddTimeButton = false,
    this.showPauseButton = false,
    this.isPaused = false,
    this.onAddTime,
    this.onPauseTime,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.black.withOpacity(0.95),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: color, width: 3),
      ),
      contentPadding: const EdgeInsets.all(24),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 500),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Color.fromRGBO(color.red, color.green, color.blue, 0.3),
              shape: BoxShape.circle,
              border: Border.all(
                color: color,
                width: 3,
              ),
            ),
            child: Icon(
              icon,
              color: Colors.white,
              size: 48,
            ),
          ),
          const SizedBox(height: 20),

          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: color,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),

          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 20),

          if (countdownSeconds != null)
            Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: color,
                      width: 3,
                    ),
                  ),
                  child: Text(
                    countdownSeconds!.toString(),
                    style: TextStyle(
                      color: color,
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                Text(
                  countdownSeconds == 1 ? 'DETIK TERAKHIR!' : 'DETIK LAGI',
                  style: TextStyle(
                    color: color,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),

                LinearProgressIndicator(
                  value: countdownSeconds! / 10,
                  backgroundColor: Colors.grey.shade800,
                  color: color,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(4),
                ),
                const SizedBox(height: 10),

                Text(
                  countdownSeconds! <= 3
                      ? 'Bersiap... TV akan dimatikan!'
                      : 'Tambahkan waktu untuk mencegah TV dimatikan',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: countdownSeconds! <= 3 ? Colors.red : Colors.yellow,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),

          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.timer,
                      color: color,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      timeLeft > 0 ? '$timeLeft MENIT LAGI' : 'WAKTU HABIS',
                      style: TextStyle(
                        color: color,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                if (showPauseButton)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: isPaused ? const Color(0xFFFF9800) : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isPaused ? const Color(0xFFFF9800) : Colors.grey,
                            ),
                          ),
                          child: Text(
                            isPaused ? '⏸️ PAUSED' : '▶️ RUNNING',
                            style: TextStyle(
                              color: isPaused ? Colors.white : Colors.grey,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          if (showAddTimeButton && onAddTime != null)
            Column(
              children: [
                ElevatedButton(
                  onPressed: onAddTime,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: color,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 5,
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.qr_code_scanner),
                      SizedBox(width: 8),
                      Text(
                        'TAMBAH WAKTU SEKARANG',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),

          if (showPauseButton && onPauseTime != null)
            ElevatedButton(
              onPressed: onPauseTime,
              style: ElevatedButton.styleFrom(
                backgroundColor: isPaused ? const Color(0xFF00C853) : const Color(0xFFFF9800),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(isPaused ? Icons.play_arrow : Icons.pause),
                  const SizedBox(width: 8),
                  Text(
                    isPaused ? 'LANJUTKAN WAKTU' : 'PAUSE WAKTU',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 16),

          if (countdownSeconds != null)
            Column(
              children: [
                Text(
                  'TV akan otomatis dimatikan dalam $countdownSeconds detik',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey.shade400,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),

          if (countdownSeconds == null)
            TextButton(
              onPressed: onDismiss ?? () => Navigator.of(context).pop(),
              child: const Text(
                'Tutup (akan muncul lagi dalam 1 menit)',
                style: TextStyle(
                  color: Colors.grey,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class PSConsole {
  final String name;
  final String status;
  final int gameCount;

  PSConsole({
    required this.name,
    required this.status,
    required this.gameCount,
  });
}