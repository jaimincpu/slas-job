import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../auth/data/user_model.dart';
import '../../auth/providers/auth_providers.dart';
import '../data/profile_repository.dart';

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository();
});

/// Candidate profile completion (onboarding) & profile edit screen.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({
    super.key,
    this.existingUser,
  });

  final AppUser? existingUser;

  bool get isEditing => existingUser != null;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _addressController;
  late final TextEditingController _ageController;
  late final TextEditingController _phoneController;
  late final TextEditingController _altPhoneController;
  late final TextEditingController _experienceDetailController;

  String _gender = 'Male';
  bool _isExperienced = false;
  String _jobHours = AppConstants.jobHourOptions.first;
  String _education = AppConstants.educationLevels.first;

  PickedFilePayload? _profilePhoto;
  PickedFilePayload? _tenMarkSheet;
  PickedFilePayload? _itiMarkSheet;
  PickedFilePayload? _twelfthMarkSheet;
  PickedFilePayload? _diplomaMarkSheet;
  PickedFilePayload? _pgUgMarkSheet;
  PickedFilePayload? _govID;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final user = widget.existingUser;
    _nameController = TextEditingController(text: user?.name ?? '');
    _addressController = TextEditingController(text: user?.address ?? '');
    _ageController = TextEditingController(text: user?.age ?? '');
    _phoneController = TextEditingController(text: user?.phoneNo ?? '');
    _altPhoneController = TextEditingController(text: user?.alterPhoneNo ?? '');

    final existingExp = user?.workExperience?.trim() ?? '';
    _isExperienced =
        existingExp.isNotEmpty && existingExp.toLowerCase() != 'fresher';
    _experienceDetailController = TextEditingController(
      text: _isExperienced ? existingExp : '',
    );

    if (user?.gender == 'Female' || user?.gender == 'Male') {
      _gender = user!.gender!;
    }
    if (user?.jobHours != null &&
        AppConstants.jobHourOptions.contains(user!.jobHours)) {
      _jobHours = user.jobHours!;
    }
    if (user?.educationDetail != null) {
      final edu = user!.educationDetail!;
      if (edu == '12 passed') {
        _education = '12th passed';
      } else if (AppConstants.educationLevels.contains(edu)) {
        _education = edu;
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _ageController.dispose();
    _phoneController.dispose();
    _altPhoneController.dispose();
    _experienceDetailController.dispose();
    super.dispose();
  }

  bool get _needsTen =>
      _education == '10 passed' ||
      _education == '12th passed' ||
      _education == 'Diploma passed' ||
      _education == 'Graduation' ||
      _education == 'Post Graduation';

  bool get _needsIti => _education == 'ITI';

  bool get _needsTwelfth =>
      _education == '12th passed' ||
      _education == 'Graduation' ||
      _education == 'Post Graduation';

  bool get _needsDiploma => _education == 'Diploma passed';

  bool get _needsPgUg =>
      _education == 'Graduation' || _education == 'Post Graduation';

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 1024,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (bytes.length > AppConstants.maxProfilePhotoBytes) {
      _showSnack('Profile photo must be 1 MB or smaller.');
      return;
    }
    setState(() {
      _profilePhoto = PickedFilePayload(
        name: picked.name,
        bytes: bytes,
        extension: 'jpg',
      );
    });
  }

  Future<void> _pickPdf(void Function(PickedFilePayload) onPicked) async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (file == null) return;
    final Uint8List bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      _showSnack('Unable to read selected PDF.');
      return;
    }
    if (bytes.length > AppConstants.maxDocumentBytes) {
      _showSnack('PDF must be 1.5 MB or smaller.');
      return;
    }
    onPicked(
      PickedFilePayload(
        name: file.name,
        bytes: bytes,
        extension: file.extension ?? 'pdf',
      ),
    );
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  bool _hasDocOrExisting(PickedFilePayload? picked, String? existingUrl) {
    if (picked != null) return true;
    final url = existingUrl?.trim() ?? '';
    return url.isNotEmpty && url != 'N/A' && url.startsWith('http');
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final existing = widget.existingUser;
    if (_needsTen && !_hasDocOrExisting(_tenMarkSheet, existing?.tenMarkSheetUrl)) {
      _showSnack('Please attach your 10th Marksheet PDF.');
      return;
    }
    if (_needsIti && !_hasDocOrExisting(_itiMarkSheet, existing?.itiMarkSheetUrl)) {
      _showSnack('Please attach your ITI Marksheet PDF.');
      return;
    }
    if (_needsTwelfth &&
        !_hasDocOrExisting(_twelfthMarkSheet, existing?.twelfthMarkSheetUrl)) {
      _showSnack('Please attach your 12th Marksheet PDF.');
      return;
    }
    if (_needsDiploma &&
        !_hasDocOrExisting(_diplomaMarkSheet, existing?.diplomaMarkSheetUrl)) {
      _showSnack('Please attach your Diploma Marksheet PDF.');
      return;
    }
    if (_needsPgUg &&
        !_hasDocOrExisting(_pgUgMarkSheet, existing?.pgUgMarkSheetUrl)) {
      _showSnack('Please attach your UG/PG Marksheet PDF.');
      return;
    }
    if (!_hasDocOrExisting(_govID, existing?.govIDUrl)) {
      _showSnack('Please attach your Government ID PDF.');
      return;
    }

    final uid = ref.read(authStateProvider).valueOrNull?.uid;
    if (uid == null) {
      _showSnack('Session expired. Please sign in again.');
      return;
    }

    setState(() => _isSaving = true);
    try {
      await ref.read(profileRepositoryProvider).saveCandidateProfile(
            uid: uid,
            name: widget.isEditing ? _nameController.text : null,
            address: _addressController.text,
            age: _ageController.text,
            gender: _gender,
            phoneNo: _phoneController.text,
            alterPhoneNo: _altPhoneController.text,
            workExperience: _isExperienced
                ? _experienceDetailController.text.trim()
                : 'Fresher',
            educationDetail: _education,
            jobHours: _jobHours,
            preserveCreatedAt: widget.isEditing && existing?.createdAt != null,
            profilePhoto: _profilePhoto,
            tenMarkSheet: _tenMarkSheet,
            itiMarkSheet: _itiMarkSheet,
            twelfthMarkSheet: _twelfthMarkSheet,
            diplomaMarkSheet: _diplomaMarkSheet,
            pgUgMarkSheet: _pgUgMarkSheet,
            govID: _govID,
          );
      if (!mounted) return;
      _showSnack(
        widget.isEditing
            ? 'Profile updated successfully.'
            : 'Profile completed! Welcome to Slas Job.',
      );
      if (widget.isEditing) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      _showSnack('Failed to save profile: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profile = widget.existingUser ??
        ref.watch(currentUserProfileProvider).valueOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEditing ? 'Edit Profile' : 'Complete Your Profile',
        ),
        actions: [
          if (!widget.isEditing)
            IconButton(
              tooltip: 'Sign out',
              onPressed: _isSaving
                  ? null
                  : () => ref.read(authRepositoryProvider).signOut(),
              icon: const Icon(Icons.logout_rounded),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!widget.isEditing)
                      Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer
                              .withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'One quick step before browsing jobs: fill your details and upload your verification PDFs.',
                                style: theme.textTheme.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                    // Profile Photo Card
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Row(
                          children: [
                            if (_profilePhoto != null)
                              CircleAvatar(
                                radius: 36,
                                backgroundImage:
                                    MemoryImage(_profilePhoto!.bytes),
                              )
                            else
                              UserAvatar(
                                name: profile?.name ?? 'User',
                                imageUrl: profile?.profilePhotoUrl,
                                radius: 36,
                              ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Profile Photo',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _profilePhoto != null
                                        ? _profilePhoto!.name
                                        : 'JPG or PNG, up to 1 MB',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            FilledButton.tonalIcon(
                              onPressed: _isSaving ? null : _pickPhoto,
                              icon: const Icon(Icons.photo_camera_outlined),
                              label: const Text('Choose'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Personal Info Card
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Personal Details',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 14),
                            if (widget.isEditing) ...[
                              TextFormField(
                                controller: _nameController,
                                textCapitalization: TextCapitalization.words,
                                decoration: const InputDecoration(
                                  labelText: 'Full Name',
                                  prefixIcon: Icon(Icons.person_outline_rounded),
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().length < 2)
                                        ? 'Enter your full name'
                                        : null,
                              ),
                              const SizedBox(height: 14),
                            ],
                            TextFormField(
                              controller: _addressController,
                              maxLines: 2,
                              decoration: const InputDecoration(
                                labelText: 'Current Address',
                                prefixIcon: Icon(Icons.location_on_outlined),
                              ),
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Enter your address'
                                  : null,
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: _ageController,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                      labelText: 'Age',
                                      prefixIcon: Icon(Icons.cake_outlined),
                                    ),
                                    validator: (v) {
                                      final age = int.tryParse(v?.trim() ?? '');
                                      if (age == null || age < 16 || age > 80) {
                                        return 'Valid age (16–80)';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  flex: 2,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Gender',
                                        style: theme.textTheme.labelMedium,
                                      ),
                                      const SizedBox(height: 6),
                                      SegmentedButton<String>(
                                        segments: const [
                                          ButtonSegment(
                                            value: 'Male',
                                            label: Text('Male'),
                                          ),
                                          ButtonSegment(
                                            value: 'Female',
                                            label: Text('Female'),
                                          ),
                                        ],
                                        selected: {_gender},
                                        onSelectionChanged: (set) {
                                          setState(() => _gender = set.first);
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              decoration: const InputDecoration(
                                labelText: 'Phone Number',
                                prefixIcon: Icon(Icons.phone_outlined),
                              ),
                              validator: (v) =>
                                  (v == null || v.trim().length < 8)
                                      ? 'Enter a valid phone number'
                                      : null,
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _altPhoneController,
                              keyboardType: TextInputType.phone,
                              decoration: const InputDecoration(
                                labelText: 'Alternate Phone Number',
                                prefixIcon:
                                    Icon(Icons.phone_forwarded_outlined),
                              ),
                              validator: (v) =>
                                  (v == null || v.trim().length < 8)
                                      ? 'Enter an alternate phone number'
                                      : null,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Work & Education Card
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Work & Education',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Experience Level',
                              style: theme.textTheme.labelMedium,
                            ),
                            const SizedBox(height: 6),
                            SegmentedButton<bool>(
                              segments: const [
                                ButtonSegment(
                                  value: false,
                                  label: Text('Fresher'),
                                  icon: Icon(Icons.school_outlined),
                                ),
                                ButtonSegment(
                                  value: true,
                                  label: Text('Experienced'),
                                  icon: Icon(Icons.work_outline_rounded),
                                ),
                              ],
                              selected: {_isExperienced},
                              onSelectionChanged: (set) {
                                setState(() => _isExperienced = set.first);
                              },
                            ),
                            if (_isExperienced) ...[
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _experienceDetailController,
                                maxLines: 2,
                                decoration: const InputDecoration(
                                  labelText: 'Work Experience Details',
                                  hintText: 'e.g. 2 years in Manufacturing / QA',
                                  prefixIcon: Icon(Icons.badge_outlined),
                                ),
                                validator: (v) {
                                  if (_isExperienced &&
                                      (v == null || v.trim().isEmpty)) {
                                    return 'Describe your work experience';
                                  }
                                  return null;
                                },
                              ),
                            ],
                            const SizedBox(height: 16),
                            Text(
                              'Preferred Shift Hours',
                              style: theme.textTheme.labelMedium,
                            ),
                            const SizedBox(height: 6),
                            SegmentedButton<String>(
                              segments: AppConstants.jobHourOptions
                                  .map(
                                    (h) => ButtonSegment(
                                      value: h,
                                      label: Text(h),
                                    ),
                                  )
                                  .toList(),
                              selected: {_jobHours},
                              onSelectionChanged: (set) {
                                setState(() => _jobHours = set.first);
                              },
                            ),
                            const SizedBox(height: 16),
                            DropdownButtonFormField<String>(
                              initialValue: _education,
                              decoration: const InputDecoration(
                                labelText: 'Highest Education',
                                prefixIcon: Icon(Icons.menu_book_rounded),
                              ),
                              items: AppConstants.educationLevels
                                  .map(
                                    (level) => DropdownMenuItem(
                                      value: level,
                                      child: Text(level),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _education = value);
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Documents Card
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Verification Documents (PDF)',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Required PDFs are enabled based on your education level (max 1.5 MB each).',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 14),
                            _DocumentPickerTile(
                              label: 'Government ID',
                              requiredDoc: true,
                              picked: _govID,
                              existingUrl: widget.existingUser?.govIDUrl,
                              onPick: () =>
                                  _pickPdf((f) => setState(() => _govID = f)),
                            ),
                            if (_needsTen)
                              _DocumentPickerTile(
                                label: '10th Marksheet',
                                requiredDoc: true,
                                picked: _tenMarkSheet,
                                existingUrl: widget.existingUser?.tenMarkSheetUrl,
                                onPick: () => _pickPdf(
                                  (f) => setState(() => _tenMarkSheet = f),
                                ),
                              ),
                            if (_needsIti)
                              _DocumentPickerTile(
                                label: 'ITI Marksheet',
                                requiredDoc: true,
                                picked: _itiMarkSheet,
                                existingUrl: widget.existingUser?.itiMarkSheetUrl,
                                onPick: () => _pickPdf(
                                  (f) => setState(() => _itiMarkSheet = f),
                                ),
                              ),
                            if (_needsTwelfth)
                              _DocumentPickerTile(
                                label: '12th Marksheet',
                                requiredDoc: true,
                                picked: _twelfthMarkSheet,
                                existingUrl:
                                    widget.existingUser?.twelfthMarkSheetUrl,
                                onPick: () => _pickPdf(
                                  (f) => setState(() => _twelfthMarkSheet = f),
                                ),
                              ),
                            if (_needsDiploma)
                              _DocumentPickerTile(
                                label: 'Diploma Marksheet',
                                requiredDoc: true,
                                picked: _diplomaMarkSheet,
                                existingUrl:
                                    widget.existingUser?.diplomaMarkSheetUrl,
                                onPick: () => _pickPdf(
                                  (f) => setState(() => _diplomaMarkSheet = f),
                                ),
                              ),
                            if (_needsPgUg)
                              _DocumentPickerTile(
                                label: 'UG / PG Marksheet',
                                requiredDoc: true,
                                picked: _pgUgMarkSheet,
                                existingUrl:
                                    widget.existingUser?.pgUgMarkSheetUrl,
                                onPick: () => _pickPdf(
                                  (f) => setState(() => _pgUgMarkSheet = f),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: _isSaving ? null : _submit,
                      icon: _isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator.adaptive(
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.check_circle_outline_rounded),
                      label: Text(
                        _isSaving
                            ? 'Uploading & Saving...'
                            : (widget.isEditing
                                ? 'Save Changes'
                                : 'Complete Registration'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DocumentPickerTile extends StatelessWidget {
  const _DocumentPickerTile({
    required this.label,
    required this.requiredDoc,
    required this.picked,
    required this.existingUrl,
    required this.onPick,
  });

  final String label;
  final bool requiredDoc;
  final PickedFilePayload? picked;
  final String? existingUrl;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasExisting = existingUrl != null &&
        existingUrl!.trim().isNotEmpty &&
        existingUrl != 'N/A' &&
        existingUrl!.startsWith('http');
    final isReady = picked != null || hasExisting;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isReady
              ? const Color(0xFF059669).withValues(alpha: 0.5)
              : theme.colorScheme.outlineVariant,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isReady ? Icons.check_circle_rounded : Icons.picture_as_pdf_outlined,
            color: isReady
                ? const Color(0xFF059669)
                : theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  requiredDoc ? '$label *' : label,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  picked != null
                      ? picked!.name
                      : (hasExisting
                          ? 'Uploaded (tap to replace)'
                          : 'PDF required'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: onPick,
            child: Text(isReady ? 'Replace' : 'Upload'),
          ),
        ],
      ),
    );
  }
}
