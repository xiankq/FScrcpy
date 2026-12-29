const REPO = 'xiankq/FScrcpy';
const RELEASES_URL = `https://github.com/${REPO}/releases`;
// 国内访问 GitHub 下载常常很慢，镜像只转发安装包附件，发布页仍指向 GitHub。
const MIRRORS = {
  github: (url) => url,
  'gh-proxy': (url) => `https://gh-proxy.com/${url}`,
};
const root = document.documentElement;
const $ = (selector, scope = document) => scope.querySelector(selector);
const $$ = (selector, scope = document) => Array.from(scope.querySelectorAll(selector));

// ---------- 文案 ----------
// 静态文案在 HTML 中以 data-en 与中文并排维护；这里只放脚本生成的文字。

const STRINGS = {
  zh: {
    locale: 'zh-CN',
    htmlLang: 'zh-CN',
    toggleLabel: 'Switch to English',
    preview: '预览版',
    stable: '正式版',
    status: (tag, channel, date, cached) => `${tag} · ${channel} · ${date}${cached ? ' · 已收录版本' : ''}`,
    statusFallback: '请在 GitHub Releases 查看公开版本。',
    allAssets: '在版本发布页查看附件',
    downloadFor: (name, detail) => `下载 ${name} 版${detail ? `（${detail}）` : ''}`,
    recommendNote: '其他安装包见下方列表。',
    iosGuide: 'iPhone 和 iPad 安装说明',
    iosPackages: '查看 iOS 安装包',
    openReleases: '打开 GitHub Releases',
    platformNames: { windows: 'Windows', macos: 'macOS', linux: 'Linux', android: 'Android', ios: 'iOS' },
    arch: { arm64: 'Apple 芯片', x64: 'Intel' },
    packages: {
      windows: {
        'x64-setup.exe': 'x64 · 安装程序',
        'x64-portable.zip': 'x64 · 便携版 ZIP',
        'arm64-setup.exe': 'ARM64 · 安装程序',
        'arm64-portable.zip': 'ARM64 · 便携版 ZIP',
      },
      macos: { 'arm64.dmg': 'Apple 芯片 · DMG', 'x64.dmg': 'Intel · DMG' },
      android: {
        'universal.apk': '通用 APK',
        'arm64-v8a.apk': 'arm64-v8a',
        'armeabi-v7a.apk': 'armeabi-v7a',
        'x86_64.apk': 'x86_64',
      },
      ios: {
        'iphoneos-arm64-unsigned.ipa': '真机 · 未签名 IPA',
        'iphoneos-arm64-unsigned.tar.gz': '真机 · 未签名归档',
        'ios-simulator-arm64.tar.gz': 'Apple 芯片 Mac · 模拟器包',
        'ios-simulator-arm64-debug.tar.gz': 'Apple 芯片 Mac · 模拟器包',
      },
    },
    gallery: [
      ['workbench', '使用示例数据的工作台截图与 Pixel 8 Pro 远控示意'],
      ['screen', '整机画面、远控工具面板和多个独立应用窗口'],
      ['files', '手机文件、按日期排列的相册和传输进度'],
      ['connect', '附近设备、扫码配对和设备列表'],
    ],
  },
  en: {
    locale: 'en',
    htmlLang: 'en',
    toggleLabel: '切换到简体中文',
    preview: 'Preview',
    stable: 'Stable',
    status: (tag, channel, date, cached) => `${tag} · ${channel} · ${date}${cached ? ' · cached' : ''}`,
    statusFallback: 'See the public versions on GitHub Releases.',
    allAssets: 'See assets on the release page',
    downloadFor: (name, detail) => `Download for ${name}${detail ? ` (${detail})` : ''}`,
    recommendNote: 'Other packages are listed below.',
    iosGuide: 'How to install on iPhone and iPad',
    iosPackages: 'View iOS packages',
    openReleases: 'Open GitHub Releases',
    platformNames: { windows: 'Windows', macos: 'macOS', linux: 'Linux', android: 'Android', ios: 'iOS' },
    arch: { arm64: 'Apple silicon', x64: 'Intel' },
    packages: {
      windows: {
        'x64-setup.exe': 'x64 · Installer',
        'x64-portable.zip': 'x64 · Portable ZIP',
        'arm64-setup.exe': 'ARM64 · Installer',
        'arm64-portable.zip': 'ARM64 · Portable ZIP',
      },
      macos: { 'arm64.dmg': 'Apple silicon · DMG', 'x64.dmg': 'Intel · DMG' },
      android: {
        'universal.apk': 'Universal APK',
        'arm64-v8a.apk': 'arm64-v8a',
        'armeabi-v7a.apk': 'armeabi-v7a',
        'x86_64.apk': 'x86_64',
      },
      ios: {
        'iphoneos-arm64-unsigned.ipa': 'Device · Unsigned IPA',
        'iphoneos-arm64-unsigned.tar.gz': 'Device · Unsigned archive',
        'ios-simulator-arm64.tar.gz': 'Apple silicon Mac · Simulator',
        'ios-simulator-arm64-debug.tar.gz': 'Apple silicon Mac · Simulator',
      },
    },
    gallery: [
      ['workbench', 'Workbench screenshot with sample data and an illustration of the Pixel 8 Pro screen'],
      ['screen', 'Full phone screen, the remote tool panel and several standalone app windows'],
      ['files', 'Phone files, photos grouped by date and transfer progress'],
      ['connect', 'Nearby devices, QR pairing and the device list'],
    ],
  },
};

const LINUX_PACKAGES = {
  'x64.AppImage': 'x64 · AppImage',
  'x64.deb': 'x64 · DEB',
  'x64.rpm': 'x64 · RPM',
  'x64.tar.gz': 'x64 · tar.gz',
  'arm64.AppImage': 'ARM64 · AppImage',
  'arm64.deb': 'ARM64 · DEB',
  'arm64.rpm': 'ARM64 · RPM',
  'arm64.tar.gz': 'ARM64 · tar.gz',
};
STRINGS.zh.packages.linux = LINUX_PACKAGES;
STRINGS.en.packages.linux = LINUX_PACKAGES;

let lang = root.dataset.lang === 'en' ? 'en' : 'zh';
const t = () => STRINGS[lang];

function savedPreference(key) {
  try { return localStorage.getItem(key); } catch { return null; }
}
function savePreference(key, value) {
  try { localStorage.setItem(key, value); } catch { /* 隐私模式下不保存偏好 */ }
}

// 没有保存过线路时，中文访客默认走镜像，英文访客默认直连 GitHub。
const savedMirror = savedPreference('fscrcpy-mirror');
let mirror = Object.hasOwn(MIRRORS, savedMirror ?? '') ? savedMirror : null;
const currentMirror = () => mirror ?? (lang === 'zh' ? 'gh-proxy' : 'github');
const viaMirror = (url) => MIRRORS[currentMirror()](url);

// ---------- 语言切换 ----------

const translatedAttributes = ['aria-label', 'content', 'alt'];
const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)');

function applyLanguage() {
  root.lang = t().htmlLang;
  root.dataset.lang = lang;
  for (const element of $$('[data-en]')) {
    if (element.dataset.zh === undefined) element.dataset.zh = element.innerHTML;
    element.innerHTML = lang === 'en' ? element.dataset.en : element.dataset.zh;
  }
  for (const name of translatedAttributes) {
    const key = `en${name.replace(/(^|-)(\w)/g, (_, __, c) => c.toUpperCase())}`;
    for (const element of $$(`[data-en-${name}]`)) {
      const zhKey = `zh${key.slice(2)}`;
      if (element.dataset[zhKey] === undefined) element.dataset[zhKey] = element.getAttribute(name) ?? '';
      element.setAttribute(name, lang === 'en' ? element.dataset[key] : element.dataset[zhKey]);
    }
  }
  $('#lang-toggle').setAttribute('aria-label', t().toggleLabel);
  $('.preview-link').href = 'assets/readme/workbench-' + lang + '.jpg';
  showGallery(galleryIndex, false);
  renderRelease();
}

$('#lang-toggle').addEventListener('click', () => {
  lang = lang === 'en' ? 'zh' : 'en';
  savePreference('fscrcpy-lang', lang);
  const url = new URL(location.href);
  if (url.searchParams.has('lang')) {
    url.searchParams.set('lang', lang);
    history.replaceState(null, '', url);
  }
  // 支持视图过渡时整页交叉淡入，否则直接替换文字。
  if (document.startViewTransition && !reducedMotion.matches) document.startViewTransition(applyLanguage);
  else applyLanguage();
});

// ---------- 页头菜单与当前位置 ----------

const nav = $('#header-nav');
const menuToggle = $('#menu-toggle');
function setMenu(open) {
  nav.classList.toggle('is-open', open);
  menuToggle.setAttribute('aria-expanded', String(open));
}
menuToggle.addEventListener('click', () => setMenu(!nav.classList.contains('is-open')));
nav.addEventListener('click', (event) => { if (event.target.closest('a')) setMenu(false); });
document.addEventListener('keydown', (event) => {
  if (event.key === 'Escape' && nav.classList.contains('is-open')) {
    setMenu(false);
    menuToggle.focus();
  }
});
document.addEventListener('click', (event) => {
  if (nav.classList.contains('is-open') && !event.target.closest('.header-bar')) setMenu(false);
});

const navLinks = $$('a', nav);
const sections = navLinks.map((link) => $(link.getAttribute('href'))).filter(Boolean);
if ('IntersectionObserver' in window) {
  const visible = new Map();
  const sectionObserver = new IntersectionObserver((entries) => {
    for (const entry of entries) visible.set(entry.target, entry.isIntersecting);
    const current = sections.find((section) => visible.get(section));
    for (const link of navLinks) {
      if (current && link.getAttribute('href') === `#${current.id}`) link.setAttribute('aria-current', 'true');
      else link.removeAttribute('aria-current');
    }
  }, { rootMargin: '-40% 0px -55% 0px' });
  sections.forEach((section) => sectionObserver.observe(section));
}

// ---------- 页头材质 ----------
// 离开顶部后页头加深阴影，提示它浮在内容之上。
const header = $('.site-header');
let headerFrame = 0;
function updateHeader() {
  headerFrame = 0;
  header.classList.toggle('is-scrolled', window.scrollY > 8);
}
window.addEventListener('scroll', () => { headerFrame ||= requestAnimationFrame(updateHeader); }, { passive: true });
updateHeader();

// ---------- 进场 ----------

const reveals = $$('.reveal');
// 同一容器里相邻的进场元素依次出现，最多错开 5 级，避免长列表等太久。
for (const element of reveals) {
  const siblings = Array.from(element.parentElement.children).filter((child) => child.classList.contains('reveal'));
  element.style.setProperty('--d', Math.min(siblings.indexOf(element), 5));
}
if ('IntersectionObserver' in window) {
  const revealObserver = new IntersectionObserver((entries) => {
    for (const entry of entries) {
      if (!entry.isIntersecting) continue;
      entry.target.classList.add('is-in');
      revealObserver.unobserve(entry.target);
    }
  }, { rootMargin: '0px 0px -8% 0px', threshold: 0.08 });
  reveals.forEach((element) => revealObserver.observe(element));
} else {
  reveals.forEach((element) => element.classList.add('is-in'));
}
window.__fscrcpySiteReady = true;

// ---------- 实机截图 ----------

const galleryTabs = $$('.gallery-tabs [role="tab"]');
const galleryImage = $('#gallery-image');
const galleryPanel = $('#g-panel');
let galleryIndex = 0;

function showGallery(index, animate = true) {
  galleryIndex = index;
  $('.gallery-tabs').style.setProperty('--index', index);
  galleryTabs.forEach((tab, position) => {
    const selected = position === index;
    tab.setAttribute('aria-selected', String(selected));
    tab.tabIndex = selected ? 0 : -1;
  });
  galleryPanel.setAttribute('aria-labelledby', galleryTabs[index].id);
  const [name, alt] = t().gallery[index];
  const imageLang = lang;
  const src = `assets/readme/${name}-${lang}.jpg`;
  galleryImage.classList.remove('is-loading');
  if (galleryImage.getAttribute('src') === src) return;
  const swap = () => {
    galleryImage.parentElement.href = src;
    galleryImage.src = src;
    galleryImage.alt = alt;
    galleryImage.width = name === 'workbench' ? 1440 : 1600;
    galleryImage.height = name === 'workbench' ? 818 : 900;
  };
  if (!animate) return swap();
  galleryImage.classList.add('is-loading');
  const preload = new Image();
  preload.onload = preload.onerror = () => {
    if (index !== galleryIndex || imageLang !== lang) return;
    swap();
    requestAnimationFrame(() => galleryImage.classList.remove('is-loading'));
  };
  preload.src = src;
}

galleryTabs.forEach((tab, index) => {
  tab.addEventListener('click', () => showGallery(index));
  tab.addEventListener('keydown', (event) => {
    const next = { ArrowLeft: index - 1, ArrowRight: index + 1, Home: 0, End: galleryTabs.length - 1 }[event.key];
    if (next === undefined) return;
    event.preventDefault();
    const target = (next + galleryTabs.length) % galleryTabs.length;
    showGallery(target);
    galleryTabs[target].focus();
  });
});

// ---------- 跨网连接说明 ----------

const remoteSetup = $('#remote-setup');
function revealRemoteSetup() {
  if (location.hash === '#remote-setup') remoteSetup.open = true;
}
window.addEventListener('hashchange', revealRemoteSetup);
for (const link of $$('a[href="#remote-setup"]')) link.addEventListener('click', () => { remoteSetup.open = true; });
revealRemoteSetup();

// ---------- 下载 ----------

async function readJson(url) {
  try {
    const response = await fetch(url, { signal: AbortSignal.timeout(6500), headers: { Accept: 'application/vnd.github+json' } });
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

/** 访问者所在的平台和架构，用于推荐安装包；无法确定架构时取最常见的一种。 */
async function detectVisitor() {
  const ua = navigator.userAgent;
  const touchMac = /Macintosh/.test(ua) && navigator.maxTouchPoints > 1;
  let platform = null;
  if (/Android/i.test(ua)) platform = 'android';
  else if (/iPhone|iPad|iPod/.test(ua) || touchMac) platform = 'ios';
  else if (/Mac OS X|Macintosh/.test(ua)) platform = 'macos';
  else if (/Windows/.test(ua)) platform = 'windows';
  else if (/Linux|X11/.test(ua) && !/CrOS/.test(ua)) platform = 'linux';

  let arch = platform === 'macos' ? 'arm64' : 'x64';
  if (/aarch64|arm64/i.test(ua)) arch = 'arm64';
  try {
    const hints = await navigator.userAgentData?.getHighEntropyValues?.(['architecture']);
    if (hints?.architecture === 'arm') arch = 'arm64';
    else if (hints?.architecture === 'x86') arch = 'x64';
  } catch { /* 浏览器拒绝提供架构时沿用默认值 */ }
  return { platform, arch };
}

const recommendedSuffix = {
  windows: (arch) => `${arch}-setup.exe`,
  macos: (arch) => `${arch}.dmg`,
  linux: (arch) => `${arch}.AppImage`,
  android: () => 'universal.apk',
};

let releaseState = null;
let visitor = { platform: null, arch: 'x64' };

function assetFor(platform, suffix) {
  if (!releaseState) return undefined;
  const packageSuffix = platform === 'ios' ? suffix : `${platform}-${suffix}`;
  // 按平台后缀匹配，旧版本的包名前缀不同也能找到。
  return releaseState.assets.find((entry) => entry.name.endsWith(`-${packageSuffix}`));
}

function formatSize(bytes) {
  if (!Number.isFinite(bytes) || bytes <= 0) return '';
  const size = new Intl.NumberFormat(t().locale, { maximumFractionDigits: 1 }).format(bytes / (1024 ** 2));
  return `${size} MB`;
}

const mirrorButtons = $$('#mirror-switch [role="radio"]');

function renderMirror() {
  const active = currentMirror();
  mirrorButtons.forEach((button, index) => {
    const checked = button.dataset.mirror === active;
    button.setAttribute('aria-checked', String(checked));
    button.tabIndex = checked ? 0 : -1;
    if (checked) $('#mirror-switch').style.setProperty('--index', index);
  });
  $('#mirror-note').hidden = active === 'github';
}

mirrorButtons.forEach((button, index) => {
  button.addEventListener('click', () => {
    mirror = button.dataset.mirror;
    savePreference('fscrcpy-mirror', mirror);
    renderRelease();
  });
  button.addEventListener('keydown', (event) => {
    if (!['ArrowLeft', 'ArrowRight'].includes(event.key)) return;
    event.preventDefault();
    const next = mirrorButtons[(index + 1) % mirrorButtons.length];
    next.click();
    next.focus();
  });
});

function renderRelease() {
  const strings = t();
  renderMirror();
  const status = $('#release-status');
  const releaseLink = $('#release-link');
  const recommendedLink = $('#recommended-link');
  const recommendedLabel = $('#recommended-label');
  const recommendedNote = $('#recommended-note');
  const heroLabel = $('#hero-download-label');
  const platform = visitor.platform;
  if (platform === 'ios') {
    $('#hero-download').href = '#ios';
    recommendedLink.href = '#ios';
    heroLabel.textContent = strings.iosGuide;
    recommendedLabel.textContent = strings.iosPackages;
  } else if (platform) {
    heroLabel.textContent = strings.downloadFor(strings.platformNames[platform]);
    if (releaseState) heroLabel.textContent += ' · ' + releaseState.release.tag_name;
  }

  $$('.platform').forEach((card) => card.classList.toggle('is-recommended', card.dataset.platform === visitor.platform));

  if (!releaseState) {
    if (releaseState === undefined) status.textContent = strings.statusFallback;
    return;
  }

  const { release, cached } = releaseState;
  const tag = release.tag_name;
  const tagUrl = `${RELEASES_URL}/tag/${encodeURIComponent(tag)}`;
  const date = new Intl.DateTimeFormat(strings.locale, { dateStyle: 'medium' }).format(new Date(release.published_at));
  status.textContent = strings.status(tag, release.prerelease ? strings.preview : strings.stable, date, cached);
  releaseLink.href = tagUrl;

  for (const card of $$('[data-platform]')) {
    const platform = card.dataset.platform;
    const links = [];
    const seen = new Set();
    for (const [suffix, label] of Object.entries(strings.packages[platform])) {
      const asset = assetFor(platform, suffix);
      if (!asset || seen.has(label)) continue;
      seen.add(label);
      const link = document.createElement('a');
      link.href = viaMirror(asset.browser_download_url);
      link.textContent = label;
      const size = formatSize(asset.size);
      if (size) {
        const small = document.createElement('small');
        small.textContent = size;
        link.append(small);
      }
      links.push(link);
    }
    const list = $('.package-list', card);
    if (links.length) {
      list.replaceChildren(...links);
    } else {
      const link = document.createElement('a');
      link.href = tagUrl;
      link.textContent = strings.allAssets;
      list.replaceChildren(link);
    }
  }
  if (platform === 'ios') return;

  const recommended = platform && recommendedSuffix[platform] ? assetFor(platform, recommendedSuffix[platform](visitor.arch)) : undefined;
  if (recommended) {
    const name = strings.platformNames[platform];
    const detail = platform === 'macos' ? strings.arch[visitor.arch] : '';
    recommendedLink.href = viaMirror(recommended.browser_download_url);
    recommendedLabel.textContent = strings.downloadFor(name, detail);
    recommendedNote.textContent = [formatSize(recommended.size), strings.recommendNote].filter(Boolean).join(' · ');
    recommendedNote.hidden = false;
  } else {
    recommendedLink.href = tagUrl;
    recommendedLabel.textContent = strings.openReleases;
    recommendedNote.hidden = true;
  }
}

async function loadRelease() {
  visitor = await detectVisitor();
  if (visitor.platform === 'ios') $('#download-list').prepend($('#ios'));
  renderRelease();
  const live = latestPublicRelease(await readJson(`https://api.github.com/repos/${REPO}/releases?per_page=10`));
  // 只接受指向本仓库发布下载地址的附件，备用记录与 API 采用同一条校验。
  const release = live ?? latestPublicRelease(await readJson('site/release.json'));
  if (!release) {
    releaseState = undefined;
    renderRelease();
    return;
  }
  const prefix = `${RELEASES_URL}/download/${encodeURIComponent(release.tag_name)}/`;
  const assets = release.assets.filter((asset) =>
    typeof asset?.name === 'string' && asset.browser_download_url === prefix + encodeURIComponent(asset.name));
  releaseState = { release, assets, cached: !live };
  renderRelease();
}

// ---------- 仓库数据 ----------

function compactNumber(value) {
  return new Intl.NumberFormat('en', { notation: 'compact', maximumFractionDigits: 1 }).format(value);
}

async function loadRepository() {
  const repo = await readJson(`https://api.github.com/repos/${REPO}`);
  if (!repo || !Number.isFinite(repo.stargazers_count)) return;
  for (const element of $$('[data-stars]')) {
    element.textContent = compactNumber(repo.stargazers_count);
    element.hidden = false;
    if (element.closest('.repo-stats')) element.parentElement.hidden = false;
  }
  if (Number.isFinite(repo.forks_count)) {
    for (const element of $$('[data-forks]')) {
      element.textContent = compactNumber(repo.forks_count);
      element.parentElement.hidden = false;
    }
  }
}

if (lang === 'en') applyLanguage();
else showGallery(0, false);
loadRelease();
loadRepository();
