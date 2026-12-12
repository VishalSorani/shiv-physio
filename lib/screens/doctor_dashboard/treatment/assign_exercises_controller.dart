import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '/data/base_class/base_controller.dart';
import '/data/models/content_item.dart';
import '/data/models/exercise.dart';
import '/data/modules/content_repository.dart';
import '/data/modules/exercise_repository.dart';
import '/widgets/app_kit.dart';
import '/widgets/app_snackbar.dart';

/// The doctor's list of home exercises for one patient.
class AssignExercisesController extends BaseController {
  static const String contentId = 'assign_exercises_content';
  static const String savingId = 'assign_exercises_saving';

  final ExerciseRepository _exerciseRepository;
  final ContentRepository _contentRepository;
  final String patientId;
  final String patientName;
  final String? planName;

  AssignExercisesController(
    this._exerciseRepository,
    this._contentRepository, {
    required this.patientId,
    required this.patientName,
    this.planName,
  });

  String get firstName => patientName.split(' ').first;

  bool _isLoading = true;
  @override
  bool get isLoading => _isLoading;
  bool _failed = false;
  bool get failed => _failed;
  bool _isSaving = false;
  bool get isSaving => _isSaving;

  final List<ExerciseDraft> _drafts = [];
  List<ExerciseDraft> get drafts => _drafts;
  final List<String> _removedIds = [];

  DateTime _startDate = DateUtils.dateOnly(DateTime.now());
  DateTime get startDate => _startDate;
  DateTime? _endDate;
  DateTime? get endDate => _endDate;

  /// Videos and photos from the clinic feed that can show an exercise.
  List<ContentItem> _demos = [];
  ContentItem? demoOf(ExerciseDraft draft) =>
      _demos.where((item) => item.id == draft.contentId).firstOrNull;

  bool get canSave =>
      !anyUploading && (_drafts.isNotEmpty || _removedIds.isNotEmpty);

  @override
  void onInit() {
    super.onInit();
    trackScreenView('doctor_assign_exercises_screen');
    load();
  }

  Future<void> load() async {
    _isLoading = true;
    _failed = false;
    update([contentId, savingId]);
    try {
      final current = await _exerciseRepository.getExercises(patientId);
      _drafts
        ..clear()
        ..addAll(current.map(ExerciseDraft.from));
      _removedIds.clear();
      if (current.isNotEmpty) {
        _startDate = DateUtils.dateOnly(
          current
              .map((e) => e.startDate)
              .reduce((a, b) => a.isBefore(b) ? a : b),
        );
        _endDate = current.first.endDate;
      }
    } catch (_) {
      _failed = true; // Logged by the repository
    }
    _isLoading = false;
    update([contentId, savingId]);
    if (!_failed) await _loadDemos();
  }

  Future<void> _loadDemos() async {
    try {
      _demos = await _contentRepository.getContentItems(
        includeExerciseDemos: true,
      );
      update([contentId]);
    } catch (_) {
      // Logged by the repository; exercises work without a demo
    }
  }

  void _changed() => update([contentId, savingId]);

  // --- Adding and removing ---

  Future<void> onAddTap() async {
    final library = ExerciseDraft.library;
    final index = await showAppOptions(
      Get.context!,
      title: 'Add an exercise'.tr,
      options: ['Write my own'.tr, for (final e in library) e.name.tr],
    );
    if (index == null) return;
    if (index > 0) {
      _drafts.add(library[index - 1].copy());
      _changed();
      return;
    }
    final draft = ExerciseDraft(name: '');
    _drafts.add(draft);
    _changed();
    await onEditTap(draft);
    if (draft.name.trim().isEmpty) {
      _drafts.remove(draft); // Closed without giving it a name
      _changed();
    }
  }

  void onRemoveTap(ExerciseDraft draft) {
    _drafts.remove(draft);
    if (draft.id != null) _removedIds.add(draft.id!);
    _changed();
  }

  // --- Dosage ---

  Future<void> pickSets(ExerciseDraft draft) async {
    final value = await _pickNumber('Sets'.tr, List.generate(10, (i) => i + 1));
    if (value == null) return;
    draft.sets = value;
    _changed();
  }

  Future<void> pickReps(ExerciseDraft draft) async {
    final value = await _pickNumber('Repetitions'.tr, const [
      1, 2, 3, 4, 5, 6, 8, 10, 12, 15, 20, 25, 30, //
    ]);
    if (value == null) return;
    draft.reps = value;
    _changed();
  }

  Future<void> pickHold(ExerciseDraft draft) async {
    const seconds = [0, 3, 5, 10, 15, 20, 30, 45, 60];
    final value = await _pickNumber(
      'Hold'.tr,
      seconds,
      label: (s) => s == 0 ? 'No hold'.tr : '@s seconds'.trParams({'s': '$s'}),
    );
    if (value == null) return;
    draft.holdSeconds = value;
    _changed();
  }

  Future<void> pickPerDay(ExerciseDraft draft) async {
    final value = await _pickNumber('Times a day'.tr, const [1, 2, 3, 4, 5, 6]);
    if (value == null) return;
    draft.perDay = value;
    _changed();
  }

  Future<int?> _pickNumber(
    String title,
    List<int> options, {
    String Function(int)? label,
  }) async {
    final index = await showAppOptions(
      Get.context!,
      title: title,
      options: options.map(label ?? (n) => '$n').toList(),
    );
    return index == null ? null : options[index];
  }

  // --- Name, steps, note and demo ---

  Future<void> onEditTap(ExerciseDraft draft) async {
    // Library exercises are kept in English and shown in the app's language
    final shownName = draft.name.tr;
    final shownSteps = draft.instructions
        .split('\n')
        .map((step) => step.trim().tr)
        .join('\n');
    final name = TextEditingController(text: shownName);
    final steps = TextEditingController(text: shownSteps);
    final note = TextEditingController(text: draft.note);
    await showAppSheet<void>(
      Get.context!,
      title: draft.name.isEmpty ? 'New exercise'.tr : 'Edit exercise'.tr,
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            label: 'Name'.tr,
            controller: name,
            textCapitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: 14),
          AppTextField(
            label: 'Steps'.tr,
            controller: steps,
            helper: 'One step on each line.'.tr,
            textCapitalization: TextCapitalization.sentences,
            maxLines: 4,
          ),
          const SizedBox(height: 14),
          AppTextField(
            label: 'Note for the patient (optional)'.tr,
            controller: note,
            hint: 'Keep the knee fully straight'.tr,
            textCapitalization: TextCapitalization.sentences,
            maxLines: 2,
          ),
          const SizedBox(height: 18),
          AppButton('Done'.tr, onPressed: () => Navigator.pop(context)),
        ],
      ),
    );
    draft
      ..name = name.text.trim().isEmpty || name.text == shownName
          ? draft.name
          : name.text.trim()
      ..instructions = steps.text == shownSteps
          ? draft.instructions
          : steps.text.trim()
      ..note = note.text.trim();
    _changed();
  }

  /// Exercises whose video or photo is being uploaded.
  final Set<ExerciseDraft> _uploading = {};
  bool isUploading(ExerciseDraft draft) => _uploading.contains(draft);
  bool get anyUploading => _uploading.isNotEmpty;

  /// Record or choose a video or photo that shows how the exercise is done,
  /// or link one of the clinic's posts.
  Future<void> onDemoTap(ExerciseDraft draft) async {
    if (isUploading(draft)) return;
    final actions = <(String, Future<void> Function())>[
      ('Record a video'.tr, () => _uploadDemo(draft, ImageSource.camera, true)),
      (
        'Choose a video from the phone'.tr,
        () => _uploadDemo(draft, ImageSource.gallery, true),
      ),
      (
        'Choose a photo from the phone'.tr,
        () => _uploadDemo(draft, ImageSource.gallery, false),
      ),
      if (_demos.isNotEmpty)
        ('Pick a clinic video or photo'.tr, () => _linkPost(draft)),
      if (draft.contentId != null)
        (
          'Remove the video or photo'.tr,
          () async {
            draft.contentId = null;
            _changed();
          },
        ),
    ];
    final index = await showAppOptions(
      Get.context!,
      title: 'Video or photo for this exercise'.tr,
      options: [for (final (label, _) in actions) label],
    );
    if (index == null) return;
    await actions[index].$2();
  }

  Future<void> _linkPost(ExerciseDraft draft) async {
    final index = await showAppOptions(
      Get.context!,
      title: 'Show this video or photo'.tr,
      options: [for (final item in _demos) item.title.tr],
      selectedIndex: _demos.indexWhere((d) => d.id == draft.contentId),
    );
    if (index == null) return;
    draft.contentId = _demos[index].id;
    _changed();
  }

  Future<void> _uploadDemo(
    ExerciseDraft draft,
    ImageSource source,
    bool isVideo,
  ) async {
    final XFile? file;
    try {
      final picker = ImagePicker();
      file = isVideo
          ? await picker.pickVideo(
              source: source,
              maxDuration: const Duration(minutes: 3),
            )
          : await picker.pickImage(source: source, imageQuality: 85);
    } catch (_) {
      AppSnackBar.error(
        title: 'Could not open the camera or gallery'.tr,
        message: 'Allow access in the phone settings and try again.'.tr,
      );
      return;
    }
    if (file == null) return;
    _uploading.add(draft);
    _changed();
    try {
      final demo = await _contentRepository.uploadExerciseDemo(
        filePath: file.path,
        fileName: file.name,
        type: isVideo ? ContentType.video : ContentType.image,
        title: draft.name.isEmpty ? 'Exercise' : draft.name,
      );
      _demos.insert(0, demo);
      draft.contentId = demo.id;
      trackAnalyticsEvent('exercise_demo_uploaded');
      AppSnackBar.success(
        title: isVideo ? 'Video added'.tr : 'Photo added'.tr,
        message: '@name will see it with this exercise.'.trParams({
          'name': firstName,
        }),
      );
    } catch (_) {
      AppSnackBar.error(
        title: 'Could not upload'.tr,
        message: 'Check your internet connection and try again.'.tr,
      );
    }
    _uploading.remove(draft);
    _changed();
  }

  // --- Dates ---

  Future<void> pickStartDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: Get.context!,
      initialDate: _startDate,
      firstDate: _startDate.isBefore(today) ? _startDate : today,
      lastDate: DateUtils.addDaysToDate(today, 365),
    );
    if (picked == null) return;
    _startDate = picked;
    if (_endDate?.isBefore(picked) ?? false) _endDate = null;
    _changed();
  }

  Future<void> pickEndDate() async {
    final picked = await showDatePicker(
      context: Get.context!,
      initialDate: _endDate ?? DateUtils.addDaysToDate(_startDate, 14),
      firstDate: _startDate,
      lastDate: DateUtils.addDaysToDate(_startDate, 365),
    );
    if (picked == null) return;
    _endDate = picked;
    _changed();
  }

  Future<void> onSave() async {
    if (_isSaving || !canSave) return;
    _isSaving = true;
    update([savingId]);
    try {
      await handleAsyncOperation(
        () => _exerciseRepository.saveExercises(
          patientId: patientId,
          drafts: _drafts,
          removedIds: _removedIds,
          startDate: _startDate,
          endDate: _endDate,
        ),
        showLoading: false,
      );
      trackAnalyticsEvent(
        'exercises_assigned',
        parameters: {'count': _drafts.length},
      );
      Get.back(result: true);
      AppSnackBar.success(
        title: 'Exercises saved'.tr,
        message: '@name sees them in the Exercises tab.'.trParams({
          'name': patientName,
        }),
      );
    } catch (_) {
      // Already reported by handleAsyncOperation
      _isSaving = false;
      update([savingId]);
    }
  }

  @override
  void handleNetworkChange(bool isConnected) {
    handleNetworkChangeDefault(isConnected);
    if (isConnected && _failed) load();
  }
}
