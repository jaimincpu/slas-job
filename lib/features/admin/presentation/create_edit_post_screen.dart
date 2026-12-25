import 'dart:typed_data';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/utils/date_utils.dart';
import '../../jobs/data/job_post_model.dart';
import '../../jobs/providers/job_providers.dart';

class CreateEditPostScreen extends ConsumerStatefulWidget {
  const CreateEditPostScreen({
    super.key,
    this.postId,
  });

  final String? postId;

  bool get isEditing => postId != null;

  @override
  ConsumerState<CreateEditPostScreen> createState() =>
      _CreateEditPostScreenState();
}

class _CreateEditPostScreenState extends ConsumerState<CreateEditPostScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descController = TextEditingController();

  DateTime? _expiresAt;
  Uint8List? _imageBytes;
  String? _existingImageUrl;
  bool _initialized = false;
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _hydrateFromPost(JobPost post) {
    if (_initialized) return;
    _initialized = true;
    _nameController.text = post.companyName;
    _descController.text = post.companyDescription;
    _expiresAt = post.postExpiredData;
    _existingImageUrl = post.companyImage;
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 65,
      maxWidth: 1280,
    );
    if (picked == null) return;
    final ext = picked.name.split('.').last.toLowerCase();
    if (!['jpg', 'jpeg', 'png'].contains(ext)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Only JPG, JPEG, and PNG images allowed.')),
      );
      return;
    }
    final bytes = await picked.readAsBytes();
    setState(() => _imageBytes = bytes);
  }

  Future<void> _pickExpiry() async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _expiresAt ?? now.add(const Duration(days: 7)),
      firstDate: DateTime(2022),
      lastDate: DateTime(2032),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: _expiresAt != null
          ? TimeOfDay.fromDateTime(_expiresAt!)
          : const TimeOfDay(hour: 18, minute: 0),
    );
    if (pickedTime == null) return;

    setState(() {
      _expiresAt = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (!widget.isEditing && _imageBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a company banner image.')),
      );
      return;
    }
    if (_expiresAt == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please choose an expiration date/time.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final repo = ref.read(jobRepositoryProvider);
      if (widget.isEditing) {
        await repo.updatePost(
          postId: widget.postId!,
          companyName: _nameController.text,
          companyDescription: _descController.text,
          expiresAt: _expiresAt,
          newImageBytes: _imageBytes,
        );
      } else {
        await repo.createPost(
          companyName: _nameController.text,
          companyDescription: _descController.text,
          expiresAt: _expiresAt!,
          imageBytes: _imageBytes!,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isEditing
                ? 'Company post updated.'
                : 'Company post published!',
          ),
        ),
      );
      context.pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save post: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deletePost() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Post'),
        content: const Text(
          'Are you sure you want to delete this job post? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _saving = true);
    try {
      await ref.read(jobRepositoryProvider).deletePost(widget.postId!);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Post deleted.')),
      );
      context.pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: $e')),
      );
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (widget.isEditing) {
      final postAsync = ref.watch(postByIdProvider(widget.postId!));
      final post = postAsync.valueOrNull;
      if (post != null) {
        _hydrateFromPost(post);
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit Post' : 'New Company Post'),
        actions: [
          if (widget.isEditing)
            IconButton(
              tooltip: 'Delete post',
              onPressed: _saving ? null : _deletePost,
              icon: Icon(Icons.delete_outline_rounded, color: theme.colorScheme.error),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Image Banner Picker
                    GestureDetector(
                      onTap: _saving ? null : _pickImage,
                      child: Container(
                        height: 200,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest
                              .withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: theme.colorScheme.outlineVariant,
                          ),
                        ),
                        child: _imageBytes != null
                            ? Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.memory(_imageBytes!, fit: BoxFit.cover),
                                  Positioned(
                                    bottom: 10,
                                    right: 10,
                                    child: Chip(
                                      label: const Text('Change Image'),
                                      avatar: const Icon(Icons.edit, size: 16),
                                    ),
                                  ),
                                ],
                              )
                            : (_existingImageUrl != null &&
                                    _existingImageUrl!.startsWith('http'))
                                ? Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      CachedNetworkImage(
                                        imageUrl: _existingImageUrl!,
                                        fit: BoxFit.cover,
                                      ),
                                      Positioned(
                                        bottom: 10,
                                        right: 10,
                                        child: Chip(
                                          label: const Text('Replace Image'),
                                          avatar:
                                              const Icon(Icons.edit, size: 16),
                                        ),
                                      ),
                                    ],
                                  )
                                : Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.add_photo_alternate_outlined,
                                        size: 44,
                                        color: theme.colorScheme.primary,
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Tap to upload banner image',
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Recommended 16:9 (1080x720) • JPG or PNG',
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          color: theme
                                              .colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _nameController,
                              textCapitalization: TextCapitalization.words,
                              decoration: const InputDecoration(
                                labelText: 'Company Name',
                                prefixIcon: Icon(Icons.business_outlined),
                              ),
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty)
                                      ? 'Enter company name'
                                      : null,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _descController,
                              maxLines: 6,
                              decoration: const InputDecoration(
                                labelText: 'Job / Company Description',
                                alignLabelWithHint: true,
                                prefixIcon: Padding(
                                  padding: EdgeInsets.only(bottom: 92),
                                  child: Icon(Icons.description_outlined),
                                ),
                              ),
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty)
                                      ? 'Enter job description'
                                      : null,
                            ),
                            const SizedBox(height: 16),
                            ListTile(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side: BorderSide(
                                  color: theme.colorScheme.outlineVariant,
                                ),
                              ),
                              leading: const Icon(Icons.event_available_rounded),
                              title: const Text('Expiration Date & Time'),
                              subtitle: Text(
                                _expiresAt != null
                                    ? formatDateTime(_expiresAt)
                                    : 'Tap to choose deadline',
                              ),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: _saving ? null : _pickExpiry,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    FilledButton.icon(
                      onPressed: _saving ? null : _submit,
                      icon: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator.adaptive(
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.publish_rounded),
                      label: Text(
                        _saving
                            ? 'Saving...'
                            : (widget.isEditing
                                ? 'Save Changes'
                                : 'Publish Post'),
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
