
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:solufine/features/plant_doctor_gemini/data/services/plant_diagnosis_service.dart';

import '../../data/models/plant_diagnosis_model.dart';
import '../../data/services/plant_reminder_service.dart';

class PlantDoctorGeminiPage extends StatefulWidget {
  final String apiKey;

  const PlantDoctorGeminiPage({
    super.key,
    required this.apiKey,
  });

  @override
  State<PlantDoctorGeminiPage> createState() =>
      _PlantDoctorGeminiPageState();
}

class _PlantDoctorGeminiPageState
    extends State<PlantDoctorGeminiPage> {
  final ImagePicker _picker = ImagePicker();

  final PlantDiagnosisService _diagnoser =
      PlantDiagnosisService();

  final ReminderService _reminders =
      ReminderService();

  Uint8List? _photo;
  PlantDiagnosis? _result;

  List<CareReminder> _schedule = [];

  bool _busy = false;
  bool _picking = false;
  bool _reminderBusy = false;
  bool _remindersReady = false;

  String _error = '';
  String _status = '';
  String _reminderError = '';

  int _tab = 0;

  Color get primary =>
      Theme.of(context).colorScheme.primary;

  Color get surface =>
      Theme.of(context).colorScheme.surface;

  bool get disabled => _busy || _picking;

  @override
  void initState() {
    super.initState();

    _restorePhoto();
    _initReminders();
  }

  // ==========================================================
  // INITIALIZE REMINDERS
  // ==========================================================

  Future<void> _initReminders() async {
    if (!Platform.isAndroid) {
      if (mounted) {
        setState(() {
          _reminderError =
              'Reminders are available on Android only.';
        });
      }

      return;
    }

    try {
      await _reminders.initialize();

      final values = await _reminders.all();

      if (!mounted) return;

      setState(() {
        _schedule = values;
        _remindersReady = true;
        _reminderError = '';
      });
    } catch (e) {
      debugPrint('Reminder initialization: $e');

      if (mounted) {
        setState(() {
          _reminderError =
              'Unable to initialize reminders.';
        });
      }
    }
  }

  // ==========================================================
  // RESTORE LOST CAMERA IMAGE
  // ==========================================================

  Future<void> _restorePhoto() async {
    if (!Platform.isAndroid) return;

    setState(() => _picking = true);

    try {
      final lost = await _picker.retrieveLostData();

      if (lost.files?.isNotEmpty == true) {
        await _setPhoto(lost.files!.first);
      } else if (lost.exception != null && mounted) {
        setState(() {
          _error =
              'Photo selection was interrupted.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Unable to restore photo.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _picking = false);
      }
    }
  }

  Future<void> _setPhoto(XFile file) async {
    final bytes = await file.readAsBytes();

    if (!mounted) return;

    if (bytes.isEmpty) {
      throw const FormatException('Empty photo.');
    }

    setState(() {
      _photo = bytes;
      _result = null;
      _error = '';
    });
  }

  // ==========================================================
  // CAMERA AND GALLERY
  // ==========================================================

  Future<void> _pick(ImageSource source) async {
    if (disabled) return;

    setState(() {
      _picking = true;
      _error = '';
    });

    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 90,
      );

      if (file != null) {
        await _setPhoto(file);
      }
    } catch (e) {
      debugPrint('Image picker error: $e');

      if (mounted) {
        setState(() {
          _error =
              'Unable to open photo. Check permissions.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _picking = false);
      }
    }
  }

  // ==========================================================
  // ANALYZE PLANT
  // ==========================================================

  Future<void> _analyze() async {
    if (disabled || _photo == null) return;

    FocusScope.of(context).unfocus();

    if (widget.apiKey.trim().isEmpty) {
      setState(() {
        _error = 'Gemini API key is not configured.';
      });

      return;
    }

    setState(() {
      _busy = true;
      _result = null;
      _error = '';
      _status = 'Preparing plant photo...';
    });

    try {
      final result = await _diagnoser.diagnose(
        _photo!,
        widget.apiKey,
        onStatus: (status) {
          if (mounted) {
            setState(() => _status = status);
          }
        },
      );

      if (mounted) {
        setState(() => _result = result);
      }
    } on GeminiException catch (e) {
      if (mounted) {
        setState(() => _error = e.message);
      }
    } on FormatException catch (e) {
      if (mounted) {
        setState(() => _error = e.message);
      }
    } catch (e) {
      debugPrint('Plant diagnosis error: $e');

      if (mounted) {
        setState(() {
          _error =
              'Analysis failed. Check your internet connection.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  void _toast(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // ==========================================================
  // ADD REMINDER
  // ==========================================================

  Future<void> _addReminder(
    String title,
    int days,
  ) async {
    if (!_remindersReady || _reminderBusy) return;

    setState(() => _reminderBusy = true);

    try {
      await _reminders.add(title, days);

      final values = await _reminders.all();

      if (mounted) {
        setState(() => _schedule = values);
      }

      _toast('Reminder set for every $days days.');
    } catch (e) {
      _toast(
        e is StateError
            ? e.message.toString()
            : 'Unable to schedule reminder.',
      );
    } finally {
      if (mounted) {
        setState(() => _reminderBusy = false);
      }
    }
  }

  // ==========================================================
  // DELETE REMINDER
  // ==========================================================

  Future<void> _removeReminder(
    CareReminder reminder,
  ) async {
    if (_reminderBusy) return;

    setState(() => _reminderBusy = true);

    try {
      await _reminders.remove(reminder);

      final values = await _reminders.all();

      if (mounted) {
        setState(() => _schedule = values);
      }

      _toast('Reminder removed.');
    } catch (_) {
      _toast('Unable to remove reminder.');
    } finally {
      if (mounted) {
        setState(() => _reminderBusy = false);
      }
    }
  }

  // ==========================================================
  // COMMON UI
  // ==========================================================

  Widget _card(List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Theme.of(context)
              .colorScheme
              .outlineVariant,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _heading(String title) {
    return Text(
      title,
      style: Theme.of(context)
          .textTheme
          .titleLarge
          ?.copyWith(
            fontWeight: FontWeight.bold,
          ),
    );
  }

  // ==========================================================
  // HEADER
  // ==========================================================

  Widget _header() {
    final onPrimary =
        Theme.of(context).colorScheme.onPrimary;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  'GEMINI AI',
                  style: TextStyle(
                    color: onPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Check your crop health',
                  style: TextStyle(
                    color: onPrimary,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Scan your plant to identify visible '
                  'symptoms and get care recommendations.',
                  style: TextStyle(
                    color: onPrimary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Icon(
            Icons.eco_outlined,
            size: 65,
            color: onPrimary,
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // PHOTO PREVIEW
  // ==========================================================

  Widget _photoPreview() {
    if (_photo == null) {
      return Container(
        width: double.infinity,
        height: 190,
        decoration: BoxDecoration(
          color: primary.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: primary.withValues(alpha: 0.25),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.add_a_photo_outlined,
              size: 50,
              color: primary,
            ),
            const SizedBox(height: 12),
            Text(
              'Upload plant photo',
              style: TextStyle(
                color: primary,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'Choose a clear image of the plant or leaf',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      );
    }

    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.memory(
            _photo!,
            width: double.infinity,
            height: 250,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) =>
                const SizedBox(
              height: 180,
              child: Center(
                child: Text('Image preview unavailable'),
              ),
            ),
          ),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: IconButton.filled(
            onPressed: disabled
                ? null
                : () {
                    setState(() {
                      _photo = null;
                      _result = null;
                      _error = '';
                    });
                  },
            icon: const Icon(Icons.close),
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // SCAN PAGE
  // ==========================================================

  Widget _scanPage() {
    return ListView(
      key: const PageStorageKey('gemini_plant_scan'),
      padding: const EdgeInsets.all(16),
      children: [
        _header(),
        const SizedBox(height: 16),
        _card([
          _heading('Plant photo'),
          const SizedBox(height: 14),
          _photoPreview(),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: disabled
                      ? null
                      : () => _pick(ImageSource.camera),
                  icon: const Icon(
                    Icons.camera_alt_outlined,
                  ),
                  label: const Text('Camera'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: disabled
                      ? null
                      : () => _pick(ImageSource.gallery),
                  icon: const Icon(
                    Icons.photo_library_outlined,
                  ),
                  label: const Text('Gallery'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton.icon(
              onPressed: disabled || _photo == null
                  ? null
                  : _analyze,
              icon: const Icon(Icons.auto_awesome),
              label: Text(
                _busy
                    ? 'Analyzing plant...'
                    : 'Analyze Plant',
              ),
            ),
          ),
          if (_busy) ...[
            const SizedBox(height: 16),
            const LinearProgressIndicator(),
            const SizedBox(height: 10),
            Text(_status),
          ],
        ]),
        if (_error.isNotEmpty) ...[
          const SizedBox(height: 16),
          _card([
            Row(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.error_outline,
                  color: Colors.red,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _error,
                    style: const TextStyle(
                      color: Colors.red,
                    ),
                  ),
                ),
              ],
            ),
          ]),
        ],
        if (_result != null) ...[
          const SizedBox(height: 16),
          ..._resultCards(_result!),
        ],
        const SizedBox(height: 20),
      ],
    );
  }

  // ==========================================================
  // DIAGNOSIS RESULT
  // ==========================================================

  List<Widget> _resultCards(PlantDiagnosis result) {
    if (!result.isPlant) {
      return [
        _card([
          const Icon(
            Icons.warning_amber_rounded,
            color: Colors.orange,
            size: 35,
          ),
          const SizedBox(height: 10),
          _heading('No plant detected'),
          const SizedBox(height: 8),
          const Text(
            'Please select a clear photo of a plant.',
          ),
        ]),
      ];
    }

    return [
      _card([
        Row(
          children: [
            Icon(Icons.eco, color: primary),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Plant identification',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Chip(
              label: Text(
                '${result.confidence} confidence',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _heading(result.name),
        const SizedBox(height: 10),
        Text('Health: ${result.health}'),
        const SizedBox(height: 8),
        Text(
          'AI Model: ${result.aiModel}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ]),
      const SizedBox(height: 14),
      _card([
        Row(
          children: [
            Icon(Icons.biotech, color: primary),
            const SizedBox(width: 8),
            Expanded(
              child: _heading('Disease Analysis'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          result.diagnosis,
          style: const TextStyle(height: 1.5),
        ),
        const SizedBox(height: 14),
        const Text(
          'This is an AI photo-based assessment, '
          'not a confirmed disease diagnosis. '
          'Consult an agricultural expert when unsure.',
          style: TextStyle(fontSize: 12),
        ),
      ]),
      if (result.treatment.isNotEmpty) ...[
        const SizedBox(height: 14),
        _card([
          _heading('Recommended Treatment'),
          const SizedBox(height: 12),
          ...result.treatment.asMap().entries.map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor:
                        primary.withValues(alpha: 0.12),
                    child: Text(
                      '${entry.key + 1}',
                      style: TextStyle(
                        color: primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      entry.value,
                      style: const TextStyle(
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ]),
      ],
      if (result.waterEveryDays > 0 ||
          result.treatEveryDays > 0) ...[
        const SizedBox(height: 14),
        _card([
          _heading('Plant Care Reminders'),
          const SizedBox(height: 8),
          const Text(
            'Check moisture and plant health before '
            'watering or applying treatment.',
          ),
          if (result.waterEveryDays > 0) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed:
                    !_remindersReady || _reminderBusy
                        ? null
                        : () => _addReminder(
                              'Check water: ${result.name}',
                              result.waterEveryDays,
                            ),
                icon: const Icon(
                  Icons.water_drop_outlined,
                ),
                label: Text(
                  'Check moisture every '
                  '${result.waterEveryDays} days',
                ),
              ),
            ),
          ],
          if (result.treatEveryDays > 0) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed:
                    !_remindersReady || _reminderBusy
                        ? null
                        : () => _addReminder(
                              'Review care: ${result.name}',
                              result.treatEveryDays,
                            ),
                icon: const Icon(Icons.spa_outlined),
                label: Text(
                  'Review care every '
                  '${result.treatEveryDays} days',
                ),
              ),
            ),
          ],
          if (_reminderError.isNotEmpty)
            Text(_reminderError),
        ]),
      ],
    ];
  }

  // ==========================================================
  // CARE SCHEDULE PAGE
  // ==========================================================

  Widget _carePage() {
    return ListView(
      key: const PageStorageKey('gemini_plant_care'),
      padding: const EdgeInsets.all(16),
      children: [
        _heading('Your Plant Care Schedule'),
        const SizedBox(height: 8),
        const Text(
          'Manage watering and plant care reminders.',
        ),
        const SizedBox(height: 16),
        if (_reminderBusy)
          const LinearProgressIndicator(),
        if (_reminderError.isNotEmpty)
          _card([Text(_reminderError)]),
        if (!_remindersReady &&
            _reminderError.isEmpty)
          const Center(
            child: CircularProgressIndicator(),
          ),
        if (_schedule.isEmpty && _remindersReady)
          _card([
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      Icons.notifications_none,
                      size: 55,
                      color: primary,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'No care reminders yet',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Analyze a plant to create one.',
                    ),
                  ],
                ),
              ),
            ),
          ]),
        for (final reminder in _schedule)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _card([
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor:
                        primary.withValues(alpha: 0.12),
                    child: Icon(
                      Icons.event_repeat,
                      color: primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text(
                          reminder.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Every ${reminder.days} days',
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _reminderBusy
                        ? null
                        : () => _removeReminder(reminder),
                    icon: const Icon(
                      Icons.delete_outline,
                      color: Colors.red,
                    ),
                  ),
                ],
              ),
            ]),
          ),
        const SizedBox(height: 10),
        const Text(
          'Android may delay background reminders '
          'depending on battery optimization.',
          style: TextStyle(fontSize: 12),
        ),
      ],
    );
  }

  // ==========================================================
  // DISPOSE
  // ==========================================================

  @override
  void dispose() {
    _diagnoser.close();
    super.dispose();
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Plant Doctor'),
        centerTitle: false,
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: IndexedStack(
          index: _tab,
          children: [
            _scanPage(),
            _carePage(),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) {
          setState(() => _tab = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.center_focus_weak),
            selectedIcon: Icon(Icons.center_focus_strong),
            label: 'Scan Plant',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Care Schedule',
          ),
        ],
      ),
    );
  }
}
