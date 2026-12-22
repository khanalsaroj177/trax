import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// =========================================================
// ANIMATED FIVE-POINT STAR
// =========================================================

class _FivePointStarPainter extends CustomPainter {
  const _FivePointStarPainter({required this.glow});

  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.shortestSide / 2;
    final innerRadius = outerRadius * 0.43;
    final path = Path();

    for (int i = 0; i < 10; i++) {
      final radius = i.isEven ? outerRadius : innerRadius;
      final angle = -math.pi / 2 + i * math.pi / 5;

      final point = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );

      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }

    path.close();

    final glowPaint = Paint()
      ..color = const Color(0xFFB9DDFF).withValues(alpha: 0.9)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, glow);

    canvas.drawPath(path, glowPaint);

    final starPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white,
          Color(0xFFB9DDFF),
        ],
      ).createShader(Offset.zero & size)
      ..style = PaintingStyle.fill;

    canvas.drawPath(path, starPaint);
  }

  @override
  bool shouldRepaint(covariant _FivePointStarPainter oldDelegate) {
    return oldDelegate.glow != glow;
  }
}

// =========================================================
// TASK MODEL
// =========================================================

class _TraxTask {
  _TraxTask({
    required this.id,
    required this.name,
    this.status = 0,
  });

  final String id;
  final String name;

  // 0 = Tasks
  // 1 = On Progress
  // 2 = Completed
  int status;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'status': status,
      };

  factory _TraxTask.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['status'];
    final status = rawStatus is int ? rawStatus : 0;

    return _TraxTask(
      id: json['id']?.toString() ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      name: json['name']?.toString() ?? '',
      status: status >= 0 && status <= 2 ? status : 0,
    );
  }
}

// =========================================================
// MAIN
// =========================================================

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp>
    with TickerProviderStateMixin {
  bool _isDarkMode = true;
  bool _isMoonNight = false;

  bool _showAccountMenu = false;
  bool _showCreateProject = false;
  bool _showCreateTask = false;

  bool _taskNameError = false;
  bool _projectNameError = false;
  bool _isLoadingProjects = true;
  bool _insideProject = false;

  // Swipe-to-delete state.
  bool _showProjectDelete = false;

  // Currently revealed task delete action (shared across all three pages).
  String? _revealedTaskId;

  // NEW: Project awaiting confirmation.
  bool _showDeleteConfirmation = false;
  String? _projectPendingDeletion;

  int _selectedIndex = -1;
  int _selectedProjectIndex = 0;

  final TextEditingController _projectController =
      TextEditingController();

  final TextEditingController _taskController =
      TextEditingController();

  final FixedExtentScrollController _projectScrollController =
      FixedExtentScrollController();

  final List<String> _projects = [];
  final Map<String, List<_TraxTask>> _tasksByProject = {};

  late AnimationController _animationController;
  late AnimationController _clockController;

  late Animation<double> _floatAnimation;
  late Animation<double> _scaleAnimation;

  static const String _storageKey = 'trax_saved_projects';
  static const String _tasksStorageKey = 'trax_saved_tasks';

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _floatAnimation = Tween<double>(
      begin: -4,
      end: 4,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );

    _scaleAnimation = Tween<double>(
      begin: 0.96,
      end: 1.05,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );

    _clockController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();

    _loadProjects();
  }

  // =========================================================
  // LOAD AND SAVE PROJECTS
  // =========================================================

  Future<void> _loadProjects() async {
    final prefs = await SharedPreferences.getInstance();

    final savedProjects =
        prefs.getStringList(_storageKey) ?? [];

    final savedTasksJson = prefs.getString(_tasksStorageKey);

    final Map<String, dynamic> decodedTasks =
        savedTasksJson == null
            ? <String, dynamic>{}
            : (jsonDecode(savedTasksJson)
                as Map<String, dynamic>);

    if (!mounted) return;

    setState(() {
      _projects.addAll(savedProjects);

      for (final project in _projects) {
        final rawTasks =
            decodedTasks[project] as List<dynamic>? ?? [];

        _tasksByProject[project] = rawTasks
            .map(
              (item) => _TraxTask.fromJson(
                Map<String, dynamic>.from(item as Map),
              ),
            )
            .toList();
      }

      _isLoadingProjects = false;
      _selectedProjectIndex = 0;
      _showProjectDelete = false;
    });
  }

  Future<void> _saveProjects() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setStringList(
      _storageKey,
      List<String>.from(_projects),
    );

    await prefs.setString(
      _tasksStorageKey,
      jsonEncode(
        _tasksByProject.map(
          (project, tasks) => MapEntry(
            project,
            tasks.map((task) => task.toJson()).toList(),
          ),
        ),
      ),
    );
  }

  // =========================================================
  // DELETE CONFIRMATION
  // =========================================================

  // Clicking the trash icon opens the confirmation popup.
  // It does NOT delete anything yet.
  void _openDeleteConfirmation() {
    if (_insideProject ||
        _projects.isEmpty ||
        !_showProjectDelete ||
        _selectedProjectIndex >= _projects.length) {
      return;
    }

    setState(() {
      _projectPendingDeletion =
          _projects[_selectedProjectIndex];
      _showDeleteConfirmation = true;
    });
  }

  // NO: Close popup and keep the project.
  void _cancelDeleteProject() {
    setState(() {
      _showDeleteConfirmation = false;
      _projectPendingDeletion = null;
      _showProjectDelete = false;
    });
  }

  // YES: Permanently delete the confirmed project.
  Future<void> _confirmDeleteProject() async {
    final project = _projectPendingDeletion;

    if (!_showDeleteConfirmation || project == null) {
      return;
    }

    final deletedIndex = _projects.indexOf(project);

    if (deletedIndex == -1) {
      _cancelDeleteProject();
      return;
    }

    setState(() {
      _projects.removeAt(deletedIndex);

      // Remove tasks belonging to the deleted project.
      _tasksByProject.remove(project);

      _showDeleteConfirmation = false;
      _projectPendingDeletion = null;
      _showProjectDelete = false;

      if (_projects.isEmpty) {
        _selectedProjectIndex = 0;
      } else if (deletedIndex >= _projects.length) {
        _selectedProjectIndex = _projects.length - 1;
      } else {
        _selectedProjectIndex = deletedIndex;
      }
    });

    // Return the wheel to a valid selected project.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _projects.isEmpty) return;

      if (_projectScrollController.hasClients) {
        _projectScrollController.jumpToItem(
          _selectedProjectIndex,
        );
      }
    });

    await _saveProjects();

    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context);

    messenger.hideCurrentSnackBar();

    messenger.showSnackBar(
      SnackBar(
        content: Text('$project deleted successfully'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // NEW: Centered confirmation popup.
  Widget _buildDeleteConfirmationOverlay() {
    return Positioned.fill(
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Block interaction with the project list.
          Positioned.fill(
            child: ModalBarrier(
              color: Colors.black.withValues(alpha: 0.65),
              dismissible: false,
            ),
          ),

          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 16,
              ),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.82, end: 1.0),
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutBack,
                builder: (context, scale, child) {
                  return Transform.scale(
                    scale: scale,
                    child: child,
                  );
                },
                child: Container(
                  width: 330,
                  padding: const EdgeInsets.fromLTRB(
                    24, 25, 24, 22,
                  ),
                  decoration: BoxDecoration(
                    color: _panelColor,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: const Color(0xFFFF6262)
                          .withValues(alpha: 0.55),
                      width: 1.3,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: 0.4,
                        ),
                        blurRadius: 30,
                        spreadRadius: 3,
                      ),
                      BoxShadow(
                        color: const Color(0xFFFF4055)
                            .withValues(alpha: 0.12),
                        blurRadius: 18,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Red circular delete symbol.
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFFFF8585),
                              Color(0xFFE83E50),
                              Color(0xFFB91F38),
                            ],
                          ),
                          border: Border.all(
                            color: const Color(0xFFFFA0A0),
                            width: 1.3,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFFF4055)
                                  .withValues(alpha: 0.35),
                              blurRadius: 15,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.delete_outline_rounded,
                          color: Colors.white,
                          size: 31,
                        ),
                      ),

                      const SizedBox(height: 17),

                      Text(
                        'Delete project?',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          color: _textColor,
                        ),
                      ),

                      const SizedBox(height: 12),

                      Text(
                        'Are you sure you want to delete',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          color: _textColor,
                        ),
                      ),

                      const SizedBox(height: 5),

                      Text(
                        _projectPendingDeletion ?? '',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: _activeColor,
                        ),
                      ),

                      const SizedBox(height: 10),

                      Text(
                        'All tasks in this project will also '
                        'be permanently deleted.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: _inactiveColor,
                        ),
                      ),

                      const SizedBox(height: 23),

                      Row(
                        children: [
                          // NO: Keep project.
                          Expanded(
                            child: SizedBox(
                              height: 48,
                              child: OutlinedButton(
                                onPressed: _cancelDeleteProject,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: _textColor,
                                  side: BorderSide(
                                    color: _inactiveColor
                                        .withValues(alpha: 0.7),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular(14),
                                  ),
                                ),
                                child: const Text(
                                  'No',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(width: 12),

                          // YES: Delete project.
                          Expanded(
                            child: SizedBox(
                              height: 48,
                              child: ElevatedButton(
                                onPressed: _confirmDeleteProject,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                      const Color(0xFFE83E50),
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular(14),
                                  ),
                                ),
                                child: const Text(
                                  'Yes',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // FLOATING MOON HOLDER
  // =========================================================

  void _toggleTheme() {
    setState(() {
      _isMoonNight = !_isMoonNight;
    });
  }

  // =========================================================
  // NAVIGATION
  // =========================================================

  void _selectPage(int index) {
    if (!_insideProject || _showDeleteConfirmation) return;

    setState(() {
      _selectedIndex = index;
      _revealedTaskId = null;
    });
  }

  void _goBackToProjects() {
    setState(() {
      _insideProject = false;
      _revealedTaskId = null;
      _selectedIndex = -1;
      _showProjectDelete = false;
    });
  }

  void _selectProject() {
    if (_projects.isEmpty || _showDeleteConfirmation) return;

    setState(() {
      _insideProject = true;
      _selectedIndex = 0;
      _showProjectDelete = false;
    });
  }

  // =========================================================
  // TASK CREATION AND STATUS MANAGEMENT
  // =========================================================

  void _openCreateTask() {
    _taskController.clear();

    setState(() {
      _taskNameError = false;
      _showCreateTask = true;
    });
  }

  void _closeCreateTask() {
    setState(() {
      _showCreateTask = false;
      _taskNameError = false;
    });

    _taskController.clear();
  }

  Future<void> _createTask() async {
    final name = _taskController.text.trim();

    if (name.isEmpty) {
      setState(() => _taskNameError = true);
      return;
    }

    if (!_insideProject || _projects.isEmpty) return;

    final project = _projects[_selectedProjectIndex];

    setState(() {
      _tasksByProject.putIfAbsent(project, () => []);

      _tasksByProject[project]!.add(
        _TraxTask(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          name: name,
        ),
      );

      _showCreateTask = false;
      _taskNameError = false;
    });

    _taskController.clear();

    await _saveProjects();
  }

  Future<void> _moveTask(
    _TraxTask task,
    int newStatus,
  ) async {
    if (!_insideProject || _projects.isEmpty) return;

    final project = _projects[_selectedProjectIndex];
    final tasks = _tasksByProject[project] ?? [];

    final index = tasks.indexWhere(
      (item) => item.id == task.id,
    );

    if (index == -1) return;

    setState(() {
      _revealedTaskId = null;
      tasks[index].status = newStatus;
    });

    await _saveProjects();
  }

  void _revealTaskDelete(_TraxTask task) {
    if (_revealedTaskId == task.id) return;
    setState(() => _revealedTaskId = task.id);
  }

  void _hideTaskDelete() {
    if (_revealedTaskId == null) return;
    setState(() => _revealedTaskId = null);
  }

  Future<void> _deleteTask(_TraxTask task) async {
    if (!_insideProject || _projects.isEmpty) return;
    final project = _projects[_selectedProjectIndex];
    final tasks = _tasksByProject[project];
    if (tasks == null || !tasks.any((item) => item.id == task.id)) return;
    setState(() {
      tasks.removeWhere((item) => item.id == task.id);
      _revealedTaskId = null;
    });
    await _saveProjects();
  }

  Widget _buildTaskDeleteButton(_TraxTask task) {
    return Tooltip(
      message: 'Delete task',
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => _deleteTask(task),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFFF7777),
                  Color(0xFFE83E50),
                  Color(0xFFB91F38),
                ],
              ),
              border: Border.all(color: const Color(0xFFFFA0A0)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFF4055).withValues(alpha: 0.3),
                  blurRadius: 10,
                ),
              ],
            ),
            child: const Icon(Icons.delete_outline_rounded,
                color: Colors.white, size: 22),
          ),
        ),
      ),
    );
  }

  // =========================================================
  // PROJECT CREATION
  // =========================================================

  void _openCreateProject() {
    _projectController.clear();

    setState(() {
      _projectNameError = false;
      _showAccountMenu = false;
      _showProjectDelete = false;
      _showCreateProject = true;
    });
  }

  void _closeCreateProject() {
    setState(() {
      _showCreateProject = false;
      _projectNameError = false;
    });

    _projectController.clear();
  }

  Future<void> _createProject() async {
    final String projectName = _projectController.text.trim();

    final bool alreadyExists = _projects.any(
      (project) =>
          project.toLowerCase() == projectName.toLowerCase(),
    );

    if (projectName.isEmpty || alreadyExists) {
      setState(() {
        _projectNameError = true;
      });
      return;
    }

    setState(() {
      _projects.add(projectName);
      _tasksByProject.putIfAbsent(projectName, () => []);
      _selectedProjectIndex = _projects.length - 1;
      _showCreateProject = false;
      _projectNameError = false;
      _showProjectDelete = false;
    });

    _projectController.clear();

    await _saveProjects();

    if (!mounted) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      if (_projectScrollController.hasClients) {
        _projectScrollController.animateToItem(
          _selectedProjectIndex,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic,
        );
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$projectName created successfully'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _closeAccountMenu() {
    setState(() {
      _showAccountMenu = false;
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _clockController.dispose();
    _projectController.dispose();
    _taskController.dispose();
    _projectScrollController.dispose();

    super.dispose();
  }

  // =========================================================
  // COLORS
  // =========================================================

  Color get _backgroundColor => _isDarkMode
      ? const Color(0xFF101D40)
      : const Color(0xFFADD8F0);

  Color get _activeColor => _isDarkMode
      ? const Color(0xFF64D8FF)
      : const Color(0xFF075B9A);

  Color get _inactiveColor => _isDarkMode
      ? Colors.white60
      : const Color(0xFF53677F);

  Color get _textColor => _isDarkMode
      ? Colors.white
      : const Color(0xFF101D40);

  Color get _panelColor => _isDarkMode
      ? const Color(0xFF192A4D)
      : const Color(0xFFF5FAFF);

  // =========================================================
  // MAIN APPLICATION
  // =========================================================

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: _backgroundColor,
        body: AnimatedContainer(
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeInOutCubic,
          color: _backgroundColor,
          child: SafeArea(
            child: Stack(
              children: [
                Positioned.fill(
                  child: _insideProject
                      ? _buildProjectPage()
                      : _buildProjectSelectionPage(),
                ),

                // Floating moon button.
                Positioned(
                  top: 0,
                  right: 5,
                  child: _buildThemeButton(),
                ),

                // Account button only on project list.
                if (!_insideProject)
                  Positioned(
                    right: 18,
                    bottom: 22,
                    child: _buildAccountButton(),
                  ),

                if (_showAccountMenu)
                  _buildAccountOverlay(),

                if (_showCreateProject)
                  _buildCreateProjectOverlay(),

                if (_showCreateTask)
                  _buildCreateTaskOverlay(),

                // NEW: Confirmation appears above the list.
                if (_showDeleteConfirmation)
                  _buildDeleteConfirmationOverlay(),
              ],
            ),
          ),
        ),
        bottomNavigationBar: _buildBottomNavigation(),
      ),
    );
  }

  // =========================================================
  // PROJECT SELECTION SCREEN
  // =========================================================

  Widget _buildProjectSelectionPage() {
    return Stack(
      children: [
        Positioned(
          top: 5,
          left: 18,
          right: 65,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  'Trax Project',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                    color: _textColor,
                  ),
                ),
              ),

              const SizedBox(width: 13),

              GestureDetector(
                onTap: _openCreateProject,
                child: AnimatedBuilder(
                  animation: _animationController,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: 0.96 +
                          _animationController.value * 0.08,
                      child: child,
                    );
                  },
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _backgroundColor,
                      border: Border.all(
                        color: Colors.white.withValues(
                          alpha: 0.35,
                        ),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.white.withValues(
                            alpha: 0.18,
                          ),
                          blurRadius: 12,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.add_rounded,
                      size: 27,
                      color: _textColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        Positioned.fill(
          top: 75,
          bottom: 20,
          child: _buildProjectWheel(),
        ),
      ],
    );
  }

  // =========================================================
  // SCROLLABLE PROJECT WHEEL
  // =========================================================

  Widget _buildProjectWheel() {
    if (_isLoadingProjects) {
      return Center(
        child: CircularProgressIndicator(
          color: _activeColor,
          strokeWidth: 2,
        ),
      );
    }

    if (_projects.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.folder_open_rounded,
              size: 48,
              color: _inactiveColor.withValues(alpha: 0.65),
            ),
            const SizedBox(height: 14),
            Text(
              'No projects yet',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: _inactiveColor,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              'Tap + to create your first project',
              style: TextStyle(
                fontSize: 13,
                color: _inactiveColor,
              ),
            ),
          ],
        ),
      );
    }

    return Stack(
      alignment: Alignment.center,
      children: [
        // Selected project oval.
        Positioned(
          left: 20,
          right: 20,
          child: Container(
            height: 68,
            decoration: BoxDecoration(
              color: _isDarkMode
                  ? const Color(0xFF1D3158)
                  : const Color(0xFFEAF6FF),
              borderRadius: BorderRadius.circular(40),
              border: Border.all(
                color: _activeColor.withValues(alpha: 0.65),
                width: 1.3,
              ),
              boxShadow: [
                BoxShadow(
                  color: _activeColor.withValues(alpha: 0.13),
                  blurRadius: 18,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
        ),

        // Vertical scrolling.
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: ListWheelScrollView.useDelegate(
            controller: _projectScrollController,
            itemExtent: 72,
            diameterRatio: 2.5,
            perspective: 0.002,
            physics: const FixedExtentScrollPhysics(),
            onSelectedItemChanged: (index) {
              if (index == _selectedProjectIndex) {
                return;
              }

              setState(() {
                _selectedProjectIndex = index;
                _showProjectDelete = false;
              });
            },
            childDelegate: ListWheelChildBuilderDelegate(
              childCount: _projects.length,
              builder: (context, index) {
                final bool selected =
                    index == _selectedProjectIndex;

                return AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 200),
                  style: TextStyle(
                    fontSize: selected ? 20 : 16,
                    fontWeight: selected
                        ? FontWeight.w800
                        : FontWeight.w500,
                    color: selected
                        ? _textColor
                        : _inactiveColor.withValues(
                            alpha: 0.65,
                          ),
                    letterSpacing: selected ? 0.2 : 0,
                  ),
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.only(
                        left: 12,
                        right: selected
                            ? (_showProjectDelete ? 112 : 58)
                            : 12,
                      ),
                      child: Text(
                        _projects[index],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),

        // Horizontal swipe on selected project.
        Positioned(
          left: 20,
          right: 20,
          height: 68,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragEnd: (details) {
              final velocity = details.primaryVelocity ?? 0;

              if (velocity.abs() < 50) return;

              setState(() {
                _showProjectDelete = !_showProjectDelete;
              });
            },
            onTap: () {
              if (_showProjectDelete) {
                setState(() {
                  _showProjectDelete = false;
                });
              } else {
                _selectProject();
              }
            },
            child: const SizedBox.expand(),
          ),
        ),

        // Delete and check buttons.
        Positioned(
          right: 25,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (child, animation) {
                  return FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(
                      scale: animation,
                      child: child,
                    ),
                  );
                },
                child: _showProjectDelete
                    ? Padding(
                        key: const ValueKey('delete'),
                        padding: const EdgeInsets.only(right: 7),
                        child: _buildDeleteProjectButton(),
                      )
                    : const SizedBox.shrink(
                        key: ValueKey('hidden'),
                      ),
              ),

              // Circular check button.
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _selectProject,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: 49,
                  height: 49,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _backgroundColor,
                    border: Border.all(
                      color: _activeColor.withValues(
                        alpha: 0.65,
                      ),
                      width: 1.3,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _activeColor.withValues(
                          alpha: 0.20,
                        ),
                        blurRadius: 13,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    size: 28,
                    color: _textColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // =========================================================
  // CIRCULAR DELETE PROJECT BUTTON
  // =========================================================

  Widget _buildDeleteProjectButton() {
    return Tooltip(
      message: 'Delete project',
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),

          // CHANGED: Open confirmation instead of deleting.
          onTap: _openDeleteConfirmation,

          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFFF7777),
                  Color(0xFFE83E50),
                  Color(0xFFB91F38),
                ],
              ),
              border: Border.all(
                color: const Color(0xFFFFA0A0),
                width: 1.3,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFF4055)
                      .withValues(alpha: 0.35),
                  blurRadius: 14,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: const Icon(
              Icons.delete_outline_rounded,
              color: Colors.white,
              size: 25,
            ),
          ),
        ),
      ),
    );
  }

  // =========================================================
  // SELECTED PROJECT PAGE
  // =========================================================

  Widget _buildProjectPage() {
    return Stack(
      children: [
        Positioned(
          top: 5,
          left: 12,
          right: 65,
          child: Row(
            children: [
              GestureDetector(
                onTap: _goBackToProjects,
                child: SizedBox(
                  width: 40,
                  height: 42,
                  child: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: _textColor,
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  _projects[_selectedProjectIndex],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.7,
                    color: _textColor,
                  ),
                ),
              ),
            ],
          ),
        ),
        Positioned.fill(
          top: 75,
          bottom: 15,
          child: _buildSelectedPageContent(),
        ),
      ],
    );
  }

  Widget _buildSelectedPageContent() {
    if (_projects.isEmpty ||
        _selectedProjectIndex >= _projects.length) {
      return const SizedBox.shrink();
    }

    final project = _projects[_selectedProjectIndex];
    final tasks = _tasksByProject[project] ?? [];

    final visibleTasks = tasks
        .where((task) => task.status == _selectedIndex)
        .toList();

    return Stack(
      children: [
        Positioned.fill(
          bottom: _selectedIndex == 0 ? 8 : 0,
          child: visibleTasks.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _selectedIndex == 0
                            ? Icons.checklist_rounded
                            : _selectedIndex == 1
                                ? Icons.hourglass_empty_rounded
                                : Icons.task_alt_rounded,
                        size: 43,
                        color: _inactiveColor.withValues(
                          alpha: 0.55,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _selectedIndex == 0
                            ? 'No tasks yet'
                            : _selectedIndex == 1
                                ? 'Nothing in progress'
                                : 'No completed tasks',
                        style: TextStyle(
                          color: _inactiveColor,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (_selectedIndex == 0) ...[
                        const SizedBox(height: 5),
                        Text(
                          'Tap + to add your first task',
                          style: TextStyle(
                            color: _inactiveColor,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    12, 0, 12, 78,
                  ),
                  itemCount: visibleTasks.length,
                  separatorBuilder: (_, __) => Divider(
                    height: 1,
                    thickness: 0.7,
                    color: _inactiveColor.withValues(
                      alpha: 0.16,
                    ),
                    indent: 13,
                    endIndent: 13,
                  ),
                  itemBuilder: (context, index) {
                    return _buildTaskRow(
                      visibleTasks[index],
                    );
                  },
                ),
        ),

        if (_selectedIndex == 0)
          Positioned(
            right: 19,
            bottom: 18,
            child: _buildAddTaskButton(),
          ),
      ],
    );
  }

  // =========================================================
  // TASK ROW
  // =========================================================

  Widget _buildTaskRow(_TraxTask task) {
    Widget actionButton({
      required IconData icon,
      required String tooltip,
      required int destination,
      required Color color,
    }) {
      return Tooltip(
        message: tooltip,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => _moveTask(task, destination),
            child: SizedBox(
              width: 42,
              height: 44,
              child: Icon(
                icon,
                size: 23,
                color: color,
              ),
            ),
          ),
        ),
      );
    }

    final revealed = _revealedTaskId == task.id;
    return TapRegion(
      onTapOutside: (_) {
        if (_revealedTaskId == task.id) _hideTaskDelete();
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragEnd: (details) {
          _revealTaskDelete(task);
        },
        onLongPress: () => _revealTaskDelete(task),
        onTap: revealed ? _hideTaskDelete : null,
        child: Container(
      constraints: const BoxConstraints(minHeight: 58),
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: task.status == 0
                  ? _activeColor
                  : task.status == 1
                      ? const Color(0xFFFFC857)
                      : const Color(0xFF63D6A3),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              task.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: _textColor,
                fontSize: 15,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.05,
              ),
            ),
          ),
          if (revealed && _selectedIndex != 2)
            _buildTaskDeleteButton(task),
          if (_selectedIndex == 0) ...[
            actionButton(
              icon: Icons.access_time_rounded,
              tooltip: 'Move to On Progress',
              destination: 1,
              color: const Color(0xFFFFC857),
            ),
            actionButton(
              icon: Icons.check_circle_outline_rounded,
              tooltip: 'Move to Completed',
              destination: 2,
              color: const Color(0xFF63D6A3),
            ),
          ] else if (_selectedIndex == 1) ...[
            actionButton(
              icon: Icons.assignment_outlined,
              tooltip: 'Move to Tasks',
              destination: 0,
              color: _activeColor,
            ),
            actionButton(
              icon: Icons.check_circle_outline_rounded,
              tooltip: 'Move to Completed',
              destination: 2,
              color: const Color(0xFF63D6A3),
            ),
          ] else ...[
            actionButton(
              icon: Icons.assignment_outlined,
              tooltip: 'Move to Tasks',
              destination: 0,
              color: _activeColor,
            ),
            if (revealed) _buildTaskDeleteButton(task),
            actionButton(
              icon: Icons.access_time_rounded,
              tooltip: 'Move to On Progress',
              destination: 1,
              color: const Color(0xFFFFC857),
            ),
          ],
        ],
      ),
        ),
      ),
    );
  }

  // =========================================================
  // ADD TASK BUTTON
  // =========================================================

  Widget _buildAddTaskButton() {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) => Transform.scale(
        scale: 0.96 + _animationController.value * 0.08,
        child: child,
      ),
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFFFE29A),
              Color(0xFFFFB52E),
              Color(0xFFE89516),
            ],
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.75),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFFC857)
                  .withValues(alpha: 0.35),
              blurRadius: 19,
              spreadRadius: 2,
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 9,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: _openCreateTask,
            child: const Icon(
              Icons.add_rounded,
              size: 34,
              color: Color(0xFF182544),
            ),
          ),
        ),
      ),
    );
  }

  // =========================================================
  // CREATE TASK POPUP
  // =========================================================

  Widget _buildCreateTaskOverlay() {
    return _buildCreationOverlay(
      onClose: _closeCreateTask,
      title: 'Create a task',
      hint: 'Task name',
      controller: _taskController,
      error: _taskNameError,
      errorMessage: 'Please enter a task name.',
      buttonText: 'Save Task',
      onSave: _createTask,
      onChanged: (value) {
        if (_taskNameError && value.trim().isNotEmpty) {
          setState(() => _taskNameError = false);
        }
      },
    );
  }

  // =========================================================
  // FLOATING MOON BUTTON
  // =========================================================

  Widget _buildThemeButton() {
    final Color holderColor = _isMoonNight
        ? const Color(0xFF06132D)
        : Colors.white;

    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _floatAnimation.value),
          child: Transform.scale(
            scale: _scaleAnimation.value,
            child: child,
          ),
        );
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: holderColor,
          boxShadow: [
            BoxShadow(
              color: (_isMoonNight
                      ? const Color(0xFFB8D8FF)
                      : Colors.white)
                  .withValues(
                alpha: _isMoonNight ? 0.42 : 0.30,
              ),
              blurRadius: _isMoonNight ? 20 : 18,
              spreadRadius: 3,
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: _toggleTheme,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (_isMoonNight) ...[
                  Positioned(
                    top: 6,
                    left: 8,
                    child: _buildMoonStar(8, phase: 0.0),
                  ),
                  Positioned(
                    top: 7,
                    right: 7,
                    child: _buildMoonStar(7, phase: 1.1),
                  ),
                  Positioned(
                    top: 19,
                    left: 4,
                    child: _buildMoonStar(6, phase: 2.0),
                  ),
                  Positioned(
                    bottom: 6,
                    left: 10,
                    child: _buildMoonStar(7, phase: 2.8),
                  ),
                  Positioned(
                    bottom: 8,
                    right: 6,
                    child: _buildMoonStar(8, phase: 4.0),
                  ),
                ],
                Icon(
                  Icons.dark_mode_outlined,
                  size: 25,
                  color: _isMoonNight
                      ? Colors.white
                      : const Color(0xFF101D40),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMoonStar(
    double size, {
    double phase = 0,
  }) {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        final pulse = (
          math.sin(
                _animationController.value * 2 * math.pi +
                    phase,
              ) +
              1
        ) / 2;

        final scale = 0.78 + pulse * 0.42;

        return Opacity(
          opacity: 0.48 + pulse * 0.52,
          child: Transform.rotate(
            angle: _animationController.value *
                    2 *
                    math.pi +
                phase,
            child: Transform.scale(
              scale: scale,
              child: SizedBox(
                width: size,
                height: size,
                child: CustomPaint(
                  painter: _FivePointStarPainter(
                    glow: 3.0 + pulse * 3.0,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // =========================================================
  // ACCOUNT BUTTON
  // =========================================================

  Widget _buildAccountButton() {
    return GestureDetector(
      onTap: () {
        setState(() {
          _showCreateProject = false;
          _showProjectDelete = false;
          _showAccountMenu = true;
        });
      },
      child: Container(
        width: 49,
        height: 49,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _isDarkMode
              ? const Color(0xFF1D3158)
              : const Color(0xFFEAF6FF),
          border: Border.all(
            color: _activeColor.withValues(alpha: 0.55),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: _activeColor.withValues(alpha: 0.22),
              blurRadius: 16,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Icon(
          Icons.person_outline_rounded,
          size: 27,
          color: _textColor,
        ),
      ),
    );
  }

  // =========================================================
  // BOTTOM NAVIGATION
  // =========================================================

  Widget _buildBottomNavigation() {
    return Container(
      decoration: BoxDecoration(
        color: _isDarkMode
            ? const Color(0xFF0B1530)
            : const Color(0xFFEAF6FF),
        border: Border(
          top: BorderSide(
            color: _isDarkMode
                ? Colors.white.withValues(alpha: 0.10)
                : Colors.black.withValues(alpha: 0.08),
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 18,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 78,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Expanded(
                child: _buildNavItem(
                  index: 0,
                  label: 'Tasks',
                  icon: Icons.add_task_rounded,
                  onTap: () => _selectPage(0),
                ),
              ),
              Expanded(
                child: _buildNavItem(
                  index: 1,
                  label: 'On Progress',
                  icon: Icons.access_time_rounded,
                  onTap: () => _selectPage(1),
                  animatedClock: true,
                ),
              ),
              Expanded(
                child: _buildNavItem(
                  index: 2,
                  label: 'Completed',
                  icon: Icons.check_circle_rounded,
                  onTap: () => _selectPage(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required String label,
    required IconData icon,
    required VoidCallback onTap,
    bool animatedClock = false,
  }) {
    final bool isSelected =
        _insideProject && _selectedIndex == index;

    final Color itemColor =
        isSelected ? _activeColor : _inactiveColor;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 35,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  if (animatedClock)
                    AnimatedBuilder(
                      animation: _clockController,
                      builder: (context, child) {
                        return Transform.rotate(
                          angle: _clockController.value *
                              2 *
                              math.pi,
                          child: child,
                        );
                      },
                      child: Icon(
                        Icons.access_time_rounded,
                        size: 31,
                        color: itemColor,
                      ),
                    )
                  else
                    Icon(
                      icon,
                      size: index == 0 ? 31 : 29,
                      color: itemColor,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 5),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 250),
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected
                    ? FontWeight.w800
                    : FontWeight.w600,
                color: itemColor,
                letterSpacing: 0.2,
              ),
              child: Text(
                label,
                maxLines: 1,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 3),
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: isSelected ? 17 : 0,
              height: 3,
              decoration: BoxDecoration(
                color: itemColor,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // CREATE PROJECT POPUP
  // =========================================================

  Widget _buildCreateProjectOverlay() {
    final bool duplicate = _projects.any(
      (project) =>
          project.toLowerCase() ==
          _projectController.text.trim().toLowerCase(),
    );

    return _buildCreationOverlay(
      onClose: _closeCreateProject,
      title: 'Name your project',
      hint: 'Project name',
      controller: _projectController,
      error: _projectNameError,
      errorMessage: duplicate
          ? 'A project with this name already exists.'
          : 'Please enter a project name.',
      buttonText: 'Create',
      onSave: _createProject,
      onChanged: (value) {
        if (_projectNameError && value.trim().isNotEmpty) {
          setState(() => _projectNameError = false);
        }
      },
    );
  }

  // =========================================================
  // SHARED CREATE PROJECT / TASK POPUP
  // =========================================================

  Widget _buildCreationOverlay({
    required VoidCallback onClose,
    required String title,
    required String hint,
    required TextEditingController controller,
    required bool error,
    required String errorMessage,
    required String buttonText,
    required VoidCallback onSave,
    required ValueChanged<String> onChanged,
  }) {
    return Positioned.fill(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onClose,
        child: Container(
          color: Colors.black.withValues(alpha: 0.48),
          child: Center(
            child: GestureDetector(
              onTap: () {},
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.85, end: 1.0),
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutBack,
                builder: (context, scale, child) {
                  return Transform.scale(
                    scale: scale,
                    child: child,
                  );
                },
                child: Container(
                  width: 310,
                  padding: const EdgeInsets.fromLTRB(
                    23, 27, 23, 23,
                  ),
                  decoration: BoxDecoration(
                    color: _panelColor,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: _activeColor.withValues(
                        alpha: 0.30,
                      ),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: 0.25,
                        ),
                        blurRadius: 30,
                        spreadRadius: 3,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          color: _textColor,
                        ),
                      ),
                      const SizedBox(height: 25),
                      TextField(
                        controller: controller,
                        autofocus: true,
                        maxLength: 20,
                        textCapitalization:
                            TextCapitalization.sentences,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: _textColor,
                        ),
                        decoration: InputDecoration(
                          hintText: hint,
                          hintStyle: TextStyle(
                            color: _inactiveColor,
                            fontSize: 15,
                          ),
                          counterText: '',
                          isDense: true,
                          contentPadding:
                              const EdgeInsets.only(
                            bottom: 10,
                          ),
                          enabledBorder: UnderlineInputBorder(
                            borderSide: BorderSide(
                              color: error
                                  ? Colors.redAccent
                                  : _inactiveColor,
                              width: error ? 2 : 1,
                            ),
                          ),
                          focusedBorder: UnderlineInputBorder(
                            borderSide: BorderSide(
                              color: error
                                  ? Colors.redAccent
                                  : _activeColor,
                              width: 2,
                            ),
                          ),
                        ),
                        onChanged: onChanged,
                        onSubmitted: (_) => onSave(),
                      ),
                      if (error)
                        Padding(
                          padding: const EdgeInsets.only(
                            top: 7,
                          ),
                          child: Text(
                            errorMessage,
                            style: const TextStyle(
                              color: Colors.redAccent,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      const SizedBox(height: 27),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: onSave,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _activeColor,
                            foregroundColor: _isDarkMode
                                ? const Color(0xFF101D40)
                                : Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            buttonText,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // =========================================================
  // ACCOUNT POPUP
  // =========================================================

  Widget _buildAccountOverlay() {
    return Positioned.fill(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _closeAccountMenu,
        child: Container(
          color: Colors.black.withValues(alpha: 0.48),
          child: Center(
            child: GestureDetector(
              onTap: () {},
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.85, end: 1.0),
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutBack,
                builder: (context, scale, child) {
                  return Transform.scale(
                    scale: scale,
                    child: child,
                  );
                },
                child: Container(
                  width: 290,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: _panelColor,
                    borderRadius: BorderRadius.circular(23),
                    border: Border.all(
                      color: _activeColor.withValues(
                        alpha: 0.30,
                      ),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: 0.25,
                        ),
                        blurRadius: 30,
                        spreadRadius: 3,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildAccountMenuItem(
                        icon: Icons.person_outline_rounded,
                        title: 'Profile',
                        onTap: _closeAccountMenu,
                      ),
                      const SizedBox(height: 10),
                      _buildAccountMenuItem(
                        icon: Icons.logout_rounded,
                        title: 'Logout',
                        isLogout: true,
                        onTap: _closeAccountMenu,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAccountMenuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool isLogout = false,
  }) {
    final Color foregroundColor = isLogout
        ? const Color(0xFFFF7777)
        : _textColor;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: 15,
            vertical: 16,
          ),
          decoration: BoxDecoration(
            color: _isDarkMode
                ? Colors.white.withValues(alpha: 0.055)
                : const Color(0xFFE5F0FA),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 23,
                color: foregroundColor,
              ),
              const SizedBox(width: 14),
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: foregroundColor,
                ),
              ),
              const Spacer(),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: foregroundColor.withValues(
                  alpha: 0.55,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}