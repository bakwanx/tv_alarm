import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../cubit/add_video_cubit.dart';
import 'video_thumbnail.dart';

/// Paste (or receive via Share) a YouTube link, preview it, add it.
/// Pops `true` when a video was added.
class AddVideoSheet extends StatelessWidget {
  const AddVideoSheet({super.key, this.initialLink});

  final String? initialLink;

  static Future<bool?> show(BuildContext context, {String? initialLink}) =>
      showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        builder: (_) => AddVideoSheet(initialLink: initialLink),
      );

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) {
        final cubit = sl<AddVideoCubit>();
        if (initialLink != null) cubit.onLinkChanged(initialLink!);
        return cubit;
      },
      child: _AddVideoView(initialLink: initialLink),
    );
  }
}

class _AddVideoView extends StatefulWidget {
  const _AddVideoView({this.initialLink});

  final String? initialLink;

  @override
  State<_AddVideoView> createState() => _AddVideoViewState();
}

class _AddVideoViewState extends State<_AddVideoView> {
  late final _controller = TextEditingController(text: widget.initialLink);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (text == null || text.isEmpty || !mounted) return;
    _controller.text = text;
    context.read<AddVideoCubit>().onLinkChanged(text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BlocConsumer<AddVideoCubit, AddVideoState>(
      listener: (context, state) {
        if (state.status == AddVideoStatus.added) {
          Navigator.of(context).pop(true);
        }
      },
      builder: (context, state) {
        final cubit = context.read<AddVideoCubit>();
        final preview = state.preview;
        final adding = state.status == AddVideoStatus.adding;
        return Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            0,
            24,
            24 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Add a video',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Tip: in the YouTube app tap Share → Wakelist.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _controller,
                autofocus: widget.initialLink == null,
                keyboardType: TextInputType.url,
                onChanged: cubit.onLinkChanged,
                decoration: InputDecoration(
                  hintText: 'https://youtu.be/…',
                  prefixIcon: const Icon(Icons.link_rounded),
                  errorText: state.status == AddVideoStatus.invalid
                      ? state.error
                      : null,
                  suffixIcon: IconButton(
                    tooltip: 'Paste',
                    icon: const Icon(Icons.content_paste_rounded),
                    onPressed: _paste,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                child: switch (state.status) {
                  AddVideoStatus.resolving => const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  _ when preview != null => Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          VideoThumbnail(url: preview.thumbnailUrl, width: 128),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  preview.title,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (preview.author.isNotEmpty)
                                  Text(
                                    preview.author,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  _ => const SizedBox.shrink(),
                },
              ),
              if (state.error != null && state.status != AddVideoStatus.invalid)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    state.error!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: preview == null || adding ? null : cubit.add,
                icon: adding
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.playlist_add_rounded),
                label: const Text('Add to playlist'),
              ),
            ],
          ),
        );
      },
    );
  }
}
