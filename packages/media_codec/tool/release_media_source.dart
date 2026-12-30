import 'dart:io';

import 'package:path/path.dart' as p;

import '../../../scripts/src/packaging.dart';
import '../../../scripts/src/repository_tooling.dart';
import 'sources.dart';

Future<void> main(List<String> args) async {
  final output = File(args.single).absolute;
  final log = PackagingLog('Media source');
  final staging = output.parent.createTempSync('media-source-');
  try {
    log.begin('verify inputs');
    verifiedPatches(sourceLock('ffmpeg'));
    final upstream = Directory(p.join(staging.path, 'upstream'))..createSync();
    for (final name in ['FFmpeg', 'dav1d', 'nv-codec-headers']) {
      final archive = await verifiedArchive(
        name,
        sourceLock(name.toLowerCase()),
      );
      await archive.copy(p.join(upstream.path, p.basename(archive.path)));
    }
    log.begin('archive');
    File(p.join(repositoryRoot().path, 'docs/releasing.md'))
        .copySync(p.join(staging.path, 'REBUILD.md'));
    copyDirectory(
      Directory(thirdParty),
      Directory(p.join(staging.path, 'third_party')),
    );
    copyDirectory(
      Directory(p.join(mediaRoot, 'tool')),
      Directory(p.join(staging.path, 'tool')),
      exclude: (name) => name == '__pycache__',
    );
    await streamTool([
      'tar',
      '-czf',
      output.path,
      'REBUILD.md',
      'upstream',
      'third_party',
      'tool',
    ], cwd: staging);
    log.done();
  } on Object catch (e) {
    log.fail(e);
    exitCode = 1;
  } finally {
    staging.deleteSync(recursive: true);
  }
}
