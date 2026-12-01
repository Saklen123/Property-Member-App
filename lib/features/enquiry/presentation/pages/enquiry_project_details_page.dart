import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:jinanam_property_member/core/constants/app_colors.dart';
import 'package:jinanam_property_member/features/enquiry/data/enquiry_portal_repository.dart';
import 'package:jinanam_property_member/features/enquiry/data/enquiry_project_models.dart';

class EnquiryProjectDetailsPage extends StatefulWidget {
  const EnquiryProjectDetailsPage({
    super.key,
    required this.projectId,
    this.repository,
  });

  final String projectId;
  final EnquiryPortalRepository? repository;

  @override
  State<EnquiryProjectDetailsPage> createState() =>
      _EnquiryProjectDetailsPageState();
}

class _EnquiryProjectDetailsPageState extends State<EnquiryProjectDetailsPage> {
  late final _repository = widget.repository ?? EnquiryPortalRepository();
  EnquiryProject? _project;
  String? _error;
  bool _isLoading = true;
  int _galleryIndex = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    if (widget.repository == null) _repository.close();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      await _repository.readEnquirySession();
      final project = await _repository.loadProject(widget.projectId);
      if (!mounted) return;
      setState(() {
        _project = project;
        _isLoading = false;
      });
    } on EnquiryPortalException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _isLoading = false;
      });
    }
  }

  Future<void> _openWebsite() async {
    final link = _project?.websiteUrl;
    if (link == null || link.trim().isEmpty) return;
    final uri = Uri.tryParse(link.trim());
    if (uri == null || !{'http', 'https'}.contains(uri.scheme)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This project website link is invalid.')),
      );
      return;
    }
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the project website.')),
      );
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '—';
    final local = date.toLocal();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    final period = local.hour < 12 ? 'AM' : 'PM';
    return '${months[local.month - 1]} ${local.day}, ${local.year} · $hour:$minute $period';
  }

  void _backToProjects() {
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final project = _project;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF111827),
        elevation: 0,
        title: Text(
          project?.name ?? 'Project Details',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.authBrand),
            )
          : _error != null || project == null
              ? _ProjectError(
                  message: _error ?? 'Project not found.',
                  onBack: _backToProjects,
                  onRetry: _load,
                )
              : _buildProject(project),
    );
  }

  Widget _buildProject(EnquiryProject project) {
    final images = project.galleryImageUrls;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
      children: [
        Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: project.status == 'Active'
                    ? const Color(0xFFDCFCE7)
                    : const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                child: Text(
                  project.status,
                  style: TextStyle(
                    color: project.status == 'Active'
                        ? const Color(0xFF15803D)
                        : const Color(0xFF4B5563),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            if (project.city?.isNotEmpty == true) ...[
              const SizedBox(width: 11),
              const Icon(
                Icons.location_on_outlined,
                color: Color(0xFF9CA3AF),
                size: 17,
              ),
              const SizedBox(width: 3),
              Expanded(
                child: Text(
                  project.city!,
                  style: const TextStyle(
                    color: Color(0xFF6B7280),
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 15),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 245,
            child: images.isEmpty
                ? Container(
                    color: const Color(0xFFE5E7EB),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.apartment_rounded,
                      color: Color(0xFF9CA3AF),
                      size: 76,
                    ),
                  )
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      PageView.builder(
                        itemCount: images.length,
                        onPageChanged: (index) =>
                            setState(() => _galleryIndex = index),
                        itemBuilder: (context, index) => Image.network(
                          images[index],
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: const Color(0xFFE5E7EB),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.broken_image_outlined,
                              color: Color(0xFF9CA3AF),
                              size: 48,
                            ),
                          ),
                        ),
                      ),
                      if (images.length > 1)
                        Positioned(
                          bottom: 12,
                          left: 0,
                          right: 0,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(
                              images.length,
                              (index) => AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 3),
                                height: 7,
                                width: index == _galleryIndex ? 18 : 7,
                                decoration: BoxDecoration(
                                  color: index == _galleryIndex
                                      ? Colors.white
                                      : Colors.white.withValues(alpha: 0.6),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 22),
        const _SectionTitle(
          icon: Icons.description_outlined,
          title: 'Description',
        ),
        if (project.tagline?.isNotEmpty == true) ...[
          const SizedBox(height: 10),
          Text(
            project.tagline!,
            style: const TextStyle(
              color: Color(0xFF111827),
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 7),
        Text(
          project.description?.isNotEmpty == true
              ? project.description!
              : 'No description available.',
          style: const TextStyle(
            color: Color(0xFF4B5563),
            fontSize: 14,
            height: 1.55,
          ),
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Project Info',
                style: TextStyle(
                  color: Color(0xFF111827),
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 15),
              _InfoRow(label: 'Name', value: project.name),
              _InfoRow(label: 'Location', value: project.city ?? '—'),
              _InfoRow(label: 'Status', value: project.status),
              _InfoRow(
                label: 'Created',
                value: _formatDate(project.createdAt),
              ),
              _InfoRow(
                label: 'Updated',
                value: _formatDate(project.updatedAt),
              ),
              if (project.highlights.isNotEmpty) ...[
                const Divider(height: 24),
                const Text(
                  'Amenities/highlights',
                  style: TextStyle(
                    color: Color(0xFF6B7280),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 9),
                for (final highlight in project.highlights)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '•  ',
                          style: TextStyle(
                            color: AppColors.authBrand,
                            fontSize: 14,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            highlight,
                            style: const TextStyle(
                              color: Color(0xFF374151),
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
        if (project.websiteUrl?.isNotEmpty == true) ...[
          const SizedBox(height: 15),
          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Project Website',
                  style: TextStyle(
                    color: Color(0xFF111827),
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _openWebsite,
                    icon: const Icon(Icons.open_in_new_rounded, size: 17),
                    label: const Text('Visit Project Website'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.authBrand,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(9),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 19, color: const Color(0xFF374151)),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            color: Color(0xFF111827),
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 82,
            child: Text(
              label.toUpperCase(),
              style: const TextStyle(
                color: Color(0xFF6B7280),
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: Color(0xFF374151),
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProjectError extends StatelessWidget {
  const _ProjectError({
    required this.message,
    required this.onBack,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onBack;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF4B5563), fontSize: 14),
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 10,
              children: [
                OutlinedButton(
                  onPressed: onBack,
                  child: const Text('Back to Projects'),
                ),
                ElevatedButton(
                  onPressed: onRetry,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.authBrand,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Try again'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
