import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fscrcpy/widgets/single_line_text.dart';
import 'package:fscrcpy/widgets/content_arrival.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/files/file_directory_notifier.dart';
import 'package:fscrcpy/pages/files/widgets/file_breadcrumbs.dart';
import 'package:fscrcpy/pages/files/widgets/file_kind_style.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/list_icon_badge.dart';
import 'package:fscrcpy/widgets/grouped_list_segment.dart';
import 'package:fscrcpy/widgets/list_row.dart';
import 'package:fscrcpy/widgets/section_title.dart';
import 'package:fscrcpy/router/navigation.dart';
import 'package:fscrcpy/widgets/async_content.dart';
import 'package:fscrcpy/widgets/device_labels.dart';
import 'package:fscrcpy/widgets/file_browser.dart';
import 'package:fscrcpy/widgets/loading_skeleton.dart';
import 'package:fscrcpy/widgets/page_chrome.dart';
import 'package:fscrcpy/widgets/page_frame.dart';
import 'package:fscrcpy/widgets/state_note.dart';
import 'package:fscrcpy/styles/locale.dart';

class FileDirectoryPickerPage extends HookConsumerWidget {
  const FileDirectoryPickerPage({
    super.key,
    required this.device,
    required this.initialPath,
  });
  final DeviceSnapshot device;
  final String initialPath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = useState(
      initialPath.startsWith('/') ? initialPath : '/sdcard',
    );
    final provider = fileDirectoryProvider((
      deviceId: device.id,
      path: path.value,
    ));
    final query = ref.watch(provider);
    final label = deviceName(device);
    Future<void> refresh() => ref.read(provider.notifier).refresh();

    return PageFrame(
      title: context.l10n.filesChooseTargetFolder,
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 深层目录和大字可能占满短窗口。只滚动路径说明，保留目录列表和确认键。
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height / 4,
            ),
            child: SingleChildScrollView(
              primary: false,
              child: SectionFooter(
                context.l10n.filesWillSendTo(label, path.value),
              ),
            ),
          ),
          const SizedBox(height: DesignTokens.spacingSm),
          AppButton(
            icon: LucideIcons.folderCheck,
            label: context.l10n.filesUseThisFolder,
            role: AppButtonRole.primary,
            expand: true,
            onPressed: query.verified
                ? () => closePage<String>(context, path.value)
                : null,
          ),
        ],
      ),
      child: CustomScrollView(
        slivers: [
          const PageChromeSliver(),
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: DesignTokens.componentPagePadding,
            ),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FileBreadcrumbs(
                    path: path.value,
                    onSelected: (next) => path.value = next,
                  ),
                  if (query.data != null && query.error != null) ...[
                    StateNote(context.l10n.filesCantVerifyFolder),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: AppButton(
                        label: context.l10n.filesRefreshFolder,
                        role: AppButtonRole.secondaryOnPage,
                        size: AppButtonSize.section,
                        onPressed: refresh,
                      ),
                    ),
                  ],
                  SectionTitle(
                    context.l10n.filesFoldersIn(fileDirectoryLabel(path.value)),
                  ),
                ],
              ),
            ),
          ),
          ContentArrival(
            sliver: true,
            state: query.data != null,
            waiting: query.loading && query.data == null,
            child: SliverMainAxisGroup(
              slivers: [
                if (query.data case final data?)
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: DesignTokens.componentPagePadding,
                    ),
                    sliver: Builder(
                      builder: (context) {
                        final directories = data.entries
                            .where((entry) => entry.isDirectory)
                            .toList();
                        if (directories.isEmpty) {
                          return SliverToBoxAdapter(
                            child: SectionFooter(
                              context.l10n.filesNoSubfolders,
                            ),
                          );
                        }
                        return SliverList.builder(
                          itemCount: directories.length,
                          itemBuilder: (context, index) {
                            final directory = directories[index];
                            final enabled =
                                fileCanOpen(directory) && query.verified;
                            return GroupedListSegment.at(
                              key: ValueKey(directory.path),
                              index: index,
                              count: directories.length,
                              separatorIndent: tileRowSeparatorIndent,
                              child: AppListRow(
                                leading: const ListIconBadge(
                                  icon: folderKindIcon,
                                  backgroundColor: folderKindColor,
                                ),
                                title: WordSafeText(directory.name),
                                chevron: true,
                                enabled: enabled,
                                onTap: !enabled
                                    ? null
                                    : () => path.value = directory.path!,
                              ),
                            );
                          },
                        );
                      },
                    ),
                  )
                else
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: AsyncContent(
                      loading: query.loading,
                      data: query.data,
                      error: query.error,
                      onRefresh: refresh,
                      emptyTitle: context.l10n.filesFolderReadFailedTitle,
                      failure: context.l10n.filesCheckConnectionRetry,
                      loadingPlaceholder: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: DesignTokens.componentPagePadding,
                        ),
                        child: SkeletonRows(lines: 1, trailing: true),
                      ),
                      builder: (_, _) => const SizedBox.shrink(),
                    ),
                  ),
              ],
            ),
          ),
          const PageChromeBottomSliver(),
        ],
      ),
    );
  }
}
