import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:customer_app/widgets/common.dart';
import 'package:customer_app/core/constants.dart';
import 'package:customer_app/features/services/service_categories.dart';
import 'package:customer_app/core/state.dart';

class JobPostingScreen extends StatefulWidget {
  final ServiceCategory? initialCategory;

  const JobPostingScreen({super.key, this.initialCategory});

  @override
  State<JobPostingScreen> createState() => _JobPostingScreenState();
}

enum JobInputMode { text, form, voice, image }

class _JobPostingScreenState extends State<JobPostingScreen> {
  final _draft = JobDraft();
  final _textController = TextEditingController();
  final _issueController = TextEditingController();
  final _detailsController = TextEditingController();
  final _timeController = TextEditingController();
  final _budgetController = TextEditingController();
  final _voiceController = TextEditingController();
  final _locationController = TextEditingController();
  final _imagePicker = ImagePicker();
  final stt.SpeechToText _speech = stt.SpeechToText();

  JobInputMode _mode = JobInputMode.text;
  int _step = 0;
  bool _speechReady = false;
  bool _isListening = false;
  String _voiceDetectedLanguage = '';
  bool _isDetectingLocation = false;
  bool _isComposing = false;

  @override
  void dispose() {
    _speech.stop();
    _textController.dispose();
    _issueController.dispose();
    _detailsController.dispose();
    _timeController.dispose();
    _budgetController.dispose();
    _voiceController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialCategory != null) {
      _draft.category = widget.initialCategory;
    }
  }

  Future<void> _initSpeech() async {
    if (_speechReady) return;
    _speechReady = await _speech.initialize(
      onStatus: (status) {
        if (status == 'notListening' || status == 'done') {
          if (mounted) setState(() => _isListening = false);
        }
      },
      onError: (error) {
        if (mounted) {
          setState(() => _isListening = false);
          _showSnack('voiceError');
        }
      },
    );
  }

  Future<void> _startListening() async {
    await _initSpeech();
    if (!_speechReady) {
      _showSnack('voiceNotAvailable');
      return;
    }
    final localeId = await _preferredSpeechLocale();
    setState(() => _isListening = true);
    await _speech.listen(
      localeId: localeId,
      onResult: (result) {
        _voiceController.text = result.recognizedWords;
        _draft.voiceTranscript = result.recognizedWords;
        _voiceDetectedLanguage = _detectLanguageLabel(result.recognizedWords);
        if (mounted) setState(() {});
      },
    );
  }

  Future<void> _stopListening() async {
    await _speech.stop();
    if (mounted) setState(() => _isListening = false);
  }

  Future<String?> _preferredSpeechLocale() async {
    final locales = await _speech.locales();
    if (locales.isEmpty) return null;
    if (_mode != JobInputMode.voice) return locales.first.localeId;

    if (_draft.voicePreferredLanguage == VoiceLanguage.hindi) {
      return locales
              .firstWhereOrNull((l) => l.localeId.startsWith('hi'))
              ?.localeId ??
          locales.first.localeId;
    }
    return locales
            .firstWhereOrNull((l) => l.localeId.startsWith('en'))
            ?.localeId ??
        locales.first.localeId;
  }

  Future<void> _pickImage(ImageSource source) async {
    final picked = await _imagePicker.pickImage(source: source);
    if (picked == null) return;
    setState(() {
      _draft.images.add(picked);
    });
    await _analyzeImages();
  }

  Future<void> _analyzeImages() async {
    final controller = Get.find<AppController>();
    if (_draft.images.isEmpty) return;
    // Placeholder for Vision/OpenAI Vision integration.
    _draft.imageAnalysis = controller.t('imageAnalysisMock');
    setState(() {});
  }

  Future<void> _detectLocation() async {
    setState(() => _isDetectingLocation = true);
    final controller = Get.find<AppController>();

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _showSnack('locationServicesDisabled');
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        _showSnack('locationPermissionDenied');
        return;
      }
      if (permission == LocationPermission.deniedForever) {
        _showSnack('locationPermissionDeniedForever');
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      _draft.latitude = position.latitude.toStringAsFixed(5);
      _draft.longitude = position.longitude.toStringAsFixed(5);

      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        final parts = <String?>[
          place.subLocality,
          place.locality,
          place.administrativeArea,
        ].where((p) => p != null && p!.trim().isNotEmpty).toList();
        _draft.locationLabel = parts.join(', ');
      } else {
        _draft.locationLabel =
            '${_draft.latitude}, ${_draft.longitude}';
      }
      _locationController.text = _draft.locationLabel;
      _showSnack('locationDetected');
    } catch (_) {
      _showSnack('locationFetchFailed');
    } finally {
      if (mounted) setState(() => _isDetectingLocation = false);
    }
  }

  void _showSnack(String key) {
    final controller = Get.find<AppController>();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(controller.t(key))),
    );
  }

  void _nextStep() {
    if (_step < 3) {
      setState(() => _step += 1);
    } else {
      _confirmJob();
    }
  }

  void _backStep() {
    if (_step > 0) {
      setState(() => _step -= 1);
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> _confirmJob() async {
    final controller = Get.find<AppController>();
    if (_draft.category == null) {
      _showSnack('selectCategory');
      setState(() => _step = 0);
      return;
    }
    if (_draft.buildRawInput().trim().isEmpty) {
      _showSnack('addJobDetails');
      setState(() => _step = 1);
      return;
    }
    final location = _locationController.text.trim();
    if (location.isEmpty) {
      _showSnack('enterLocation');
      setState(() => _step = 2);
      return;
    }

    setState(() => _isComposing = true);
    final description = _draft.buildStructuredDescription(controller);
    final title = _draft.buildTitle(controller);
    final amount = _draft.budgetAmount;
    final imagePaths = _draft.images.map((f) => f.path).toList();

    final success = await controller.createJobRequest(
      title: title,
      description: description,
      location: location,
      amount: amount,
      timePreference: _timeController.text.trim(),
      categoryId: _draft.category!.id,
      latitude: _draft.latitude,
      longitude: _draft.longitude,
      imagePaths: imagePaths,
    );

    setState(() => _isComposing = false);

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(controller.t('jobPosted'))),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(controller.t('error'))),
        );
      }
    }
  }

  String _detectLanguageLabel(String text) {
    final controller = Get.find<AppController>();
    final hasHindi = RegExp(r'[\u0900-\u097F]').hasMatch(text);
    final hasLatin = RegExp(r'[A-Za-z]').hasMatch(text);
    if (hasHindi) return controller.t('languageHindi');
    if (hasLatin) return controller.t('languageEnglish');
    return controller.t('languageUnknown');
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AppController>();
    final theme = Theme.of(context);

    return Obx(() {
      final t = controller.t;
      return Scaffold(
        appBar: AppBar(
          title: Text(t('postJob')),
        ),
        body: Stepper(
          currentStep: _step,
          onStepContinue: _nextStep,
          onStepCancel: _backStep,
          controlsBuilder: (context, details) {
            final isLast = _step == 3;
            return Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Row(
                children: [
                  Expanded(
                    child: AppButton(
                      text: isLast ? t('confirmPost') : t('continue'),
                      onPressed: _isComposing ? () {} : details.onStepContinue!,
                      isLoading: _isComposing,
                    ),
                  ),
                  const SizedBox(width: 12),
                  if (_step > 0)
                    OutlinedButton(
                      onPressed: details.onStepCancel,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: BorderSide(
                          color: AppColors.primary.withOpacity(0.4),
                        ),
                      ),
                      child: Text(t('back')),
                    ),
                ],
              ),
            );
          },
          steps: [
            Step(
              title: Text(t('chooseCategory')),
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t('chooseCategorySubtitle'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppThemeColors.textSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ServiceCategoryGrid(
                    categories: kServiceCategories,
                    t: t,
                    selected: _draft.category,
                    onSelected: (category) {
                      setState(() => _draft.category = category);
                    },
                  ),
                ],
              ),
              isActive: _step >= 0,
            ),
            Step(
              title: Text(t('describeProblem')),
              content: _buildInputStep(t, theme),
              isActive: _step >= 1,
            ),
            Step(
              title: Text(t('locationAndSchedule')),
              content: _buildLocationStep(t, theme),
              isActive: _step >= 2,
            ),
            Step(
              title: Text(t('previewConfirm')),
              content: _buildPreviewStep(t, theme),
              isActive: _step >= 3,
            ),
          ],
        ),
      );
    });
  }

  Widget _buildInputStep(Translator t, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t('inputMode'),
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        SegmentedButton<JobInputMode>(
          segments: [
            ButtonSegment(value: JobInputMode.text, label: Text(t('modeText'))),
            ButtonSegment(value: JobInputMode.form, label: Text(t('modeForm'))),
            ButtonSegment(
              value: JobInputMode.voice,
              label: Text(t('modeVoice')),
            ),
            ButtonSegment(
              value: JobInputMode.image,
              label: Text(t('modeImage')),
            ),
          ],
          selected: {_mode},
          onSelectionChanged: (selection) {
            if (selection.isEmpty) return;
            setState(() => _mode = selection.first);
          },
          showSelectedIcon: false,
        ),
        const SizedBox(height: 16),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: _buildInputMode(t),
        ),
      ],
    );
  }

  Widget _buildInputMode(Translator t) {
    switch (_mode) {
      case JobInputMode.text:
        return AppTextField(
          key: const ValueKey('text'),
          label: t('describeIssue'),
          hintText: t('describeIssueHint'),
          controller: _textController,
          maxLines: 6,
          onChanged: (value) => _draft.textInput = value,
        );
      case JobInputMode.form:
        return Column(
          key: const ValueKey('form'),
          children: [
            AppTextField(
              label: t('issueTitle'),
              hintText: t('issueTitleHint'),
              controller: _issueController,
              onChanged: (value) => _draft.issueTitle = value,
            ),
            AppTextField(
              label: t('issueDetails'),
              hintText: t('issueDetailsHint'),
              controller: _detailsController,
              maxLines: 4,
              onChanged: (value) => _draft.issueDetails = value,
            ),
            AppTextField(
              label: t('preferredTime'),
              hintText: t('preferredTimeHint'),
              controller: _timeController,
              onChanged: (value) => _draft.preferredTime = value,
            ),
            AppTextField(
              label: t('budget'),
              hintText: t('budgetHint'),
              controller: _budgetController,
              keyboardType: TextInputType.number,
              onChanged: (value) => _draft.budget = value,
            ),
          ],
        );
      case JobInputMode.voice:
        return Column(
          key: const ValueKey('voice'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    label: t('voiceTranscript'),
                    hintText: t('voiceTranscriptHint'),
                    controller: _voiceController,
                    maxLines: 4,
                    onChanged: (value) {
                      _draft.voiceTranscript = value;
                      _voiceDetectedLanguage = _detectLanguageLabel(value);
                      setState(() {});
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: _isListening ? _stopListening : _startListening,
                  icon: Icon(
                    _isListening ? Icons.stop_circle : Icons.mic,
                    color: _isListening
                        ? AppColors.danger
                        : AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<VoiceLanguage>(
              value: _draft.voicePreferredLanguage,
              decoration: InputDecoration(
                labelText: t('voiceLanguage'),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: [
                DropdownMenuItem(
                  value: VoiceLanguage.english,
                  child: Text(t('languageEnglish')),
                ),
                DropdownMenuItem(
                  value: VoiceLanguage.hindi,
                  child: Text(t('languageHindi')),
                ),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() => _draft.voicePreferredLanguage = value);
              },
            ),
            const SizedBox(height: 6),
            Text(
              '${t('detectedLanguage')}: ${_voiceDetectedLanguage.isEmpty ? t('languageUnknown') : _voiceDetectedLanguage}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
      case JobInputMode.image:
        return Column(
          key: const ValueKey('image'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ..._draft.images.map((img) => _ImageThumb(file: img)),
                InkWell(
                  onTap: () => _showImagePickerSheet(),
                  child: Container(
                    width: 86,
                    height: 86,
                    decoration: BoxDecoration(
                      color: AppThemeColors.surface(context),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppThemeColors.divider(context),
                      ),
                    ),
                    child: const Icon(Icons.add_a_photo_outlined),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              t('imageAnalysis'),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 6),
            AppCard(
              child: Text(
                _draft.imageAnalysis.isEmpty
                    ? t('imageAnalysisHint')
                    : _draft.imageAnalysis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: _draft.imageAnalysis.isEmpty
                          ? AppThemeColors.textSecondary(context)
                          : AppThemeColors.textPrimary(context),
                    ),
              ),
            ),
          ],
        );
    }
  }

  Future<void> _showImagePickerSheet() async {
    final controller = Get.find<AppController>();
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_camera),
                title: Text(controller.t('takePhoto')),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: Text(controller.t('chooseGallery')),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLocationStep(Translator t, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTextField(
          label: t('location'),
          hintText: t('locationHint'),
          controller: _locationController,
          onChanged: (value) => _draft.locationLabel = value,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _isDetectingLocation ? null : _detectLocation,
                icon: const Icon(Icons.my_location),
                label: Text(
                  _isDetectingLocation
                      ? t('detectingLocation')
                      : t('detectLocation'),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppTextField(
                label: t('preferredTime'),
                hintText: t('preferredTimeHint'),
                controller: _timeController,
                onChanged: (value) => _draft.preferredTime = value,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          t('locationNote'),
          style: theme.textTheme.bodySmall?.copyWith(
            color: AppThemeColors.textSecondary(context),
          ),
        ),
        const SizedBox(height: 8),
        if (_draft.latitude.isNotEmpty)
          Text(
            '${t('latitude')}: ${_draft.latitude}',
            style: theme.textTheme.bodySmall,
          ),
        if (_draft.longitude.isNotEmpty)
          Text(
            '${t('longitude')}: ${_draft.longitude}',
            style: theme.textTheme.bodySmall,
          ),
      ],
    );
  }

  Widget _buildPreviewStep(Translator t, ThemeData theme) {
    final controller = Get.find<AppController>();
    final description = _draft.buildStructuredDescription(controller);
    final translated = controller.translateForUi(description);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t('jobPreview'),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              InfoRow(
                label: t('jobType'),
                value: _draft.category == null
                    ? t('notSelected')
                    : t(_draft.category!.titleKey),
              ),
              InfoRow(
                label: t('location'),
                value: _locationController.text.trim().isEmpty
                    ? t('notProvided')
                    : _locationController.text.trim(),
                translateValue: false,
              ),
              if (_draft.preferredTime.isNotEmpty)
                InfoRow(
                  label: t('preferredTime'),
                  value: _draft.preferredTime,
                  translateValue: false,
                ),
              if (_draft.budgetAmount != null)
                InfoRow(
                  label: t('budget'),
                  value: '₹${_draft.budgetAmount!.toStringAsFixed(0)}',
                  translateValue: false,
                ),
            ],
          ),
        ),
        SectionTitle(
          title: t('structuredDescription'),
          subtitle: t('structuredDescriptionSubtitle'),
        ),
        AppCard(
          child: Text(description),
        ),
        const SizedBox(height: 12),
        SectionTitle(
          title: t('translatedForProvider'),
          subtitle: t('translatedForProviderSubtitle'),
        ),
        AppCard(
          child: Text(translated),
        ),
      ],
    );
  }
}

enum VoiceLanguage { english, hindi }

class JobDraft {
  ServiceCategory? category;
  String textInput = '';
  String issueTitle = '';
  String issueDetails = '';
  String preferredTime = '';
  String budget = '';
  String voiceTranscript = '';
  String imageAnalysis = '';
  String locationLabel = '';
  String latitude = '';
  String longitude = '';
  VoiceLanguage voicePreferredLanguage = VoiceLanguage.english;
  final List<XFile> images = [];

  double? get budgetAmount {
    final cleaned = budget.replaceAll(RegExp(r'[^0-9.]'), '');
    return double.tryParse(cleaned);
  }

  String buildRawInput() {
    return [
      textInput,
      issueTitle,
      voiceTranscript,
    ].where((e) => e.trim().isNotEmpty).join('\n');
  }

  String buildTitle(AppController controller) {
    if (issueTitle.trim().isNotEmpty) return issueTitle.trim();
    if (category != null) return controller.t(category!.titleKey);
    return controller.t('jobRequest');
  }

  String buildStructuredDescription(AppController controller) {
    final buffer = StringBuffer();
    final raw = buildRawInput().trim();
    if (raw.isNotEmpty) {
      buffer.writeln(raw);
    }
    if (issueDetails.trim().isNotEmpty) {
      buffer.writeln('\n${controller.t('details')}: $issueDetails');
    }
    if (imageAnalysis.trim().isNotEmpty) {
      buffer.writeln('\n${controller.t('imageInsights')}: $imageAnalysis');
    }
    if (preferredTime.trim().isNotEmpty) {
      buffer.writeln('\n${controller.t('preferredTime')}: $preferredTime');
    }
    if (budget.trim().isNotEmpty) {
      buffer.writeln('\n${controller.t('budget')}: ₹$budget');
    }
    return buffer.toString().trim();
  }
}

class _ImageThumb extends StatelessWidget {
  final XFile file;

  const _ImageThumb({required this.file});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: file.readAsBytes(),
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(
              snapshot.data!,
              width: 86,
              height: 86,
              fit: BoxFit.cover,
            ),
          );
        }
        return Container(
          width: 86,
          height: 86,
          decoration: BoxDecoration(
            color: AppThemeColors.divider(context),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.image),
        );
      },
    );
  }
}
