const tablist = document.querySelector('.feature-tabs');
const tabs = Array.from(tablist.querySelectorAll('[role="tab"]'));
const panels = tabs.map((tab) => document.getElementById(tab.getAttribute('aria-controls')));

function selectFeature(index) {
  tablist.style.setProperty('--index', index);
  tabs.forEach((tab, position) => {
    const selected = position === index;
    tab.setAttribute('aria-selected', String(selected));
    tab.tabIndex = selected ? 0 : -1;
    panels[position].hidden = !selected;
  });
}

tabs.forEach((tab, index) => {
  panels[index].setAttribute('role', 'tabpanel');
  panels[index].setAttribute('aria-labelledby', tab.id);
  panels[index].tabIndex = 0;
  tab.addEventListener('click', () => {
    if (tab.getAttribute('aria-selected') === 'true') return;
    selectFeature(index);
    panels[index].classList.add('is-switching');
  });
  tab.addEventListener('keydown', (event) => {
    const destinations = {
      ArrowLeft: (index + tabs.length - 1) % tabs.length,
      ArrowRight: (index + 1) % tabs.length,
      Home: 0,
      End: tabs.length - 1,
    };
    const next = destinations[event.key];
    if (next === undefined) return;
    event.preventDefault();
    tabs[next].click();
    tabs[next].focus();
  });
});
selectFeature(0);
tablist.hidden = false;

const illustration = document.querySelector('.connection-art');
const motion = window.matchMedia('(prefers-reduced-motion: no-preference)');
if (motion.matches && 'IntersectionObserver' in window) {
  const observer = new IntersectionObserver(([entry]) => {
    if (!entry.isIntersecting) return;
    illustration.classList.add('is-visible');
    observer.disconnect();
  }, { threshold: 0.35 });
  observer.observe(illustration);
}

const remoteSetup = document.getElementById('remote-setup');
function revealRemoteSetup() {
  if (window.location.hash === '#remote-setup') remoteSetup.open = true;
}
window.addEventListener('hashchange', revealRemoteSetup);
document.querySelector('.faq a[href="#remote-setup"]').addEventListener('click', () => {
  remoteSetup.open = true;
});
revealRemoteSetup();

const releasesUrl = 'https://github.com/xiankq/FScrcpy/releases';
const releaseApi = 'https://api.github.com/repos/xiankq/FScrcpy/releases?per_page=10';
const status = document.getElementById('release-status');
const releaseLink = document.getElementById('release-link');
const packageTypes = {
  windows: {
    'x64-setup.exe': 'x64 · 安装包 EXE',
    'x64-portable.zip': 'x64 · 便携版 ZIP',
    'arm64-setup.exe': 'ARM64 · 安装包 EXE',
    'arm64-portable.zip': 'ARM64 · 便携版 ZIP',
  },
  macos: { 'arm64.dmg': 'Apple 芯片 · DMG', 'x64.dmg': 'Intel · DMG' },
  linux: {
    'x64.AppImage': 'x64 · AppImage',
    'x64.deb': 'x64 · DEB',
    'x64.rpm': 'x64 · RPM',
    'x64.tar.gz': 'x64 · tar.gz',
    'arm64.AppImage': 'ARM64 · AppImage',
    'arm64.deb': 'ARM64 · DEB',
    'arm64.rpm': 'ARM64 · RPM',
    'arm64.tar.gz': 'ARM64 · tar.gz',
  },
  android: {
    'universal.apk': '通用 APK',
    'arm64-v8a.apk': 'arm64-v8a · APK',
    'armeabi-v7a.apk': 'armeabi-v7a · APK',
    'x86_64.apk': 'x86_64 · APK',
  },
  ios: {
    'ios-simulator-arm64.tar.gz': 'Apple 芯片 · 模拟器包',
    'ios-simulator-arm64-debug.tar.gz': 'Apple 芯片 · 模拟器包',
    'iphoneos-arm64-unsigned.tar.gz': 'ARM64 · 未签名真机归档',
  },
};

async function readJson(url) {
  try {
    const response = await fetch(url, { signal: AbortSignal.timeout(6500) });
    return response.ok ? await response.json() : null;
  } catch {
    return null;
  }
}

function latestPublicRelease(releases) {
  if (!Array.isArray(releases)) return undefined;
  return releases
    .filter((item) => item?.draft === false && Number.isFinite(Date.parse(item.published_at)) &&
      typeof item.tag_name === 'string' && Array.isArray(item.assets))
    .sort((a, b) => Date.parse(b.published_at) - Date.parse(a.published_at))[0];
}

async function showRelease() {
  const live = latestPublicRelease(await readJson(releaseApi));
  const release = live ?? latestPublicRelease(await readJson('site/release.json'));
  if (!release) {
    status.textContent = '请在 GitHub Releases 查看公开版本。';
    return;
  }

  const encodedTag = encodeURIComponent(release.tag_name);
  const downloadPrefix = `${releasesUrl}/download/${encodedTag}/`;
  const assets = release.assets.filter((asset) =>
    typeof asset?.name === 'string' && asset.browser_download_url === downloadPrefix + encodeURIComponent(asset.name));
  const date = new Intl.DateTimeFormat('zh-CN', { dateStyle: 'medium' }).format(new Date(release.published_at));
  const sizeFormat = new Intl.NumberFormat('zh-CN', { maximumFractionDigits: 1 });
  const channel = release.prerelease ? '预览版' : '正式版';
  status.textContent = `${release.tag_name} · ${channel} · ${date}${live ? '' : ' · 已收录版本'}`;
  releaseLink.href = `${releasesUrl}/tag/${encodedTag}`;
  releaseLink.querySelector('span').textContent = 'GitHub 版本说明';

  for (const platform of document.querySelectorAll('[data-platform]')) {
    const name = platform.dataset.platform;
    const links = [];
    for (const [suffix, label] of Object.entries(packageTypes[name])) {
      // Match the platform suffix so older release package prefixes also work.
      const packageSuffix = name === 'ios' ? suffix : `${name}-${suffix}`;
      const asset = assets.find((entry) => entry.name.endsWith(`-${packageSuffix}`));
      if (!asset) continue;
      const link = document.createElement('a');
      link.href = asset.browser_download_url;
      link.textContent = label;
      if (Number.isFinite(asset.size) && asset.size > 0) {
        const size = document.createElement('small');
        size.textContent = `${sizeFormat.format(asset.size / (1024 ** 2))} MiB`;
        link.append(size);
      }
      links.push(link);
    }
    const packages = platform.querySelector('.package-list');
    if (links.length) {
      packages.replaceChildren(...links);
    } else {
      packages.querySelector('a').href = releaseLink.href;
      packages.querySelector('a').textContent = '在版本发布页查看附件';
    }
  }
}

showRelease();
