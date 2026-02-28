import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const TasbihApp());
}

class TasbihApp extends StatelessWidget {
  const TasbihApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Wird',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: const TasbihHomePage(),
    );
  }
}

class HapticService {
  static Future<void> lightImpact() => HapticFeedback.lightImpact();
  static Future<void> mediumImpact() => HapticFeedback.mediumImpact();
  static Future<void> heavyImpact() => HapticFeedback.heavyImpact();
  static Future<void> selectionClick() => HapticFeedback.selectionClick();
  
  static Future<void> successNotification() async {
    await HapticFeedback.mediumImpact();
    await Future.delayed(const Duration(milliseconds: 100));
    await HapticFeedback.lightImpact();
  }
  
  static Future<void> warningNotification() async {
    await HapticFeedback.vibrate();
  }
}

class TasbihHomePage extends StatefulWidget {
  const TasbihHomePage({super.key});

  @override
  State<TasbihHomePage> createState() => _TasbihHomePageState();
}

class _TasbihHomePageState extends State<TasbihHomePage> {
  int _count = 0;
  int _limit = 33;
  List<int> _limitHistory = [33, 99, 100];
  late SharedPreferences _prefs;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    _prefs = await SharedPreferences.getInstance();
    final List<String>? historyStrings = _prefs.getStringList('limitHistory');
    
    setState(() {
      _count = _prefs.getInt('count') ?? 0;
      _limit = _prefs.getInt('limit') ?? 33;
      if (historyStrings != null && historyStrings.isNotEmpty) {
        _limitHistory = historyStrings.map((s) => int.parse(s)).toList();
      }
      
      if (!_limitHistory.contains(_limit)) {
        _addToHistory(_limit);
      }
    });
  }

  void _addToHistory(int value) {
    _limitHistory.remove(value);
    _limitHistory.insert(0, value);
    if (_limitHistory.length > 3) {
      _limitHistory = _limitHistory.sublist(0, 3);
    }
  }

  Future<void> _incrementCounter() async {
    if (_count < _limit) {
      setState(() {
        _count++;
      });
      _prefs.setInt('count', _count);
      _triggerHapticFeedback();
    } else {
      HapticService.warningNotification();
    }
  }

  void _triggerHapticFeedback() {
    if (_count == _limit) {
      HapticService.successNotification();
    } else if (_count >= (_limit - 5)) {
      HapticService.mediumImpact();
    } else {
      HapticService.lightImpact();
    }
  }

  Future<void> _resetCounter() async {
    setState(() {
      _count = 0;
    });
    await _prefs.setInt('count', 0);
    HapticService.successNotification();
  }

  Future<void> _setLimit(int value) async {
    setState(() {
      _limit = value;
      _addToHistory(value);
    });
    await _prefs.setInt('limit', value);
    await _prefs.setStringList('limitHistory', _limitHistory.map((e) => e.toString()).toList());
    HapticService.selectionClick();
  }

  void _showEditLimitDialog() {
    final TextEditingController controller = TextEditingController(text: _limit.toString());
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Modifier l\'objectif'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(
            hintText: 'Entrez un nouvel objectif',
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: Colors.yellow),
            ),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () {
              final int? newLimit = int.tryParse(controller.text);
              if (newLimit != null && newLimit > 0) {
                _setLimit(newLimit);
                Navigator.pop(context);
              }
            },
            child: const Text(
              'Confirmer',
              style: TextStyle(color: Colors.yellow),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 40),
            // Limit Selector
            Column(
              children: [
                const Text(
                  'OBJECTIF',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: _limitHistory.map((value) {
                    final isSelected = _limit == value;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: GestureDetector(
                        onTap: () => _setLimit(value),
                        child: Container(
                          width: 60,
                          height: 40,
                          decoration: BoxDecoration(
                            color: isSelected 
                              ? Colors.yellow.withOpacity(0.15) 
                              : Colors.white.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isSelected ? Colors.yellow : Colors.transparent,
                              width: 1,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '$value',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isSelected ? Colors.yellow : Colors.white,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
            
            const Spacer(),
            
            // Central Tasbih Button
            Column(
              children: [
                GestureDetector(
                  onTap: _incrementCounter,
                  child: Container(
                    width: 280,
                    height: 280,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1A1A1A), Colors.black],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.yellow.withOpacity(0.1),
                          blurRadius: 20,
                          spreadRadius: 2,
                        ),
                      ],
                      border: Border.all(
                        width: 2,
                        color: Colors.yellow.withOpacity(0.2),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$_count',
                      style: const TextStyle(
                        fontSize: 80,
                        fontWeight: FontWeight.w100,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                GestureDetector(
                  onTap: _showEditLimitDialog,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Objectif : $_limit',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w500,
                          color: Colors.yellow.withOpacity(0.8),
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.edit,
                        size: 16,
                        color: Colors.yellow.withOpacity(0.6),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            
            const Spacer(),
            
            // Slide To Reset
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 40),
              child: SlideToAction(
                onCompleted: _resetCounter,
                text: "Glisser pour réinitialiser",
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SlideToAction extends StatefulWidget {
  final VoidCallback onCompleted;
  final String text;

  const SlideToAction({
    super.key,
    required this.onCompleted,
    required this.text,
  });

  @override
  State<SlideToAction> createState() => _SlideToActionState();
}

class _SlideToActionState extends State<SlideToAction> {
  double _position = 0.0;
  bool _completed = false;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double maxWidth = constraints.maxWidth;
        final double buttonSize = 56.0;
        final double threshold = maxWidth - buttonSize;

        return Container(
          height: buttonSize,
          decoration: BoxDecoration(
            color: Colors.red.withOpacity(0.1),
            borderRadius: BorderRadius.circular(buttonSize / 2),
            border: Border.all(color: Colors.red.withOpacity(0.3), width: 1),
          ),
          child: Stack(
            children: [
              Center(
                child: Text(
                  widget.text,
                  style: TextStyle(
                    color: Colors.red.withOpacity(0.6),
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                  ),
                ),
              ),
              Positioned(
                left: _position,
                child: GestureDetector(
                  onPanUpdate: (details) {
                    if (_completed) return;
                    setState(() {
                      _position += details.delta.dx;
                      if (_position < 0) _position = 0;
                      if (_position > threshold) _position = threshold;
                    });
                    
                    // Subtle haptic feedback while sliding
                    if ((_position % 20).abs() < 2) {
                      HapticFeedback.selectionClick();
                    }
                  },
                  onPanEnd: (details) {
                    if (_completed) return;
                    if (_position >= threshold * 0.9) {
                      setState(() {
                        _position = threshold;
                        _completed = true;
                      });
                      widget.onCompleted();
                      // Wait a bit then reset slider state
                      Future.delayed(const Duration(milliseconds: 500), () {
                        if (mounted) {
                          setState(() {
                            _position = 0;
                            _completed = false;
                          });
                        }
                      });
                    } else {
                      setState(() {
                        _position = 0;
                      });
                      HapticFeedback.lightImpact();
                    }
                  },
                  child: Container(
                    width: buttonSize,
                    height: buttonSize,
                    decoration: BoxDecoration(
                      color: Colors.redAccent,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.red.withOpacity(0.4),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.arrow_forward_ios,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
