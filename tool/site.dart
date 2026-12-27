// Writes docs/ from lib/legal.dart: dart run tool/site.dart
import 'dart:io';
import 'package:tufftail/legal.dart';

const url = 'https://sameer348.github.io/Tufftail-Jump-Run-Adventure/', name = appName;
const about = 'A free offline one-tap platformer. Jump, glide and wall-kick through 24 levels in four lands with Pim the jerboa. No ads.';

String esc(String s) => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;');
String page(String title, String path, String description, String body) => '''<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>${esc(title)}</title>
<meta name="description" content="${esc(description)}"><link rel="canonical" href="$url$path"><link rel="icon" href="icon.png"><meta name="theme-color" content="#1f8fa8">
<meta property="og:title" content="${esc(title)}"><meta property="og:description" content="${esc(description)}"><meta property="og:image" content="${url}banner.png"><meta property="og:url" content="$url$path"><meta property="og:type" content="website"><meta name="twitter:card" content="summary_large_image">
<link rel="stylesheet" href="style.css"></head><body>$body
<footer><a href="./">$name</a><a href="privacy.html">Privacy policy</a><a href="terms.html">Terms of service</a></footer></body></html>
''';

void main() {
  String parts(List<(String, String)> p) => [for (final (h, t) in p) '<h2>${esc(h)}</h2><p>${esc(t)}</p>'].join();
  String legal(String title, String path, List<(String, String)> p) => page('$title | $name', path, '$title for $name.', '<main class="text"><p><a href="./">$name</a></p><h1>$title</h1><p>Last updated $legalDate</p>${parts(p)}</main>');
  File('docs/privacy.html').writeAsStringSync(legal('Privacy policy', 'privacy.html', privacyPolicy));
  File('docs/terms.html').writeAsStringSync(legal('Terms of service', 'terms.html', terms));
  String text(String title, List<(String, String)> p) => '$title\n$name\nLast updated $legalDate\n\n${[for (final (h, t) in p) '$h\n$t'].join('\n\n')}\n';
  File('store/privacy_policy.txt').writeAsStringSync(text('Privacy policy', privacyPolicy));
  File('store/terms_of_service.txt').writeAsStringSync(text('Terms of service', terms));
  // The listings carry the full policy after this marker.
  const mark = '<!-- privacy policy, written by tool/site.dart -->';
  for (final f in const ['google_play', 'app_store']) {
    final file = File('store/listing/$f.md'), s = file.readAsStringSync(), at = s.indexOf(mark);
    file.writeAsStringSync('${at < 0 ? '$s\n' : s.substring(0, at)}$mark\n\n## Privacy policy (full text)\n\nLink: ${url}privacy.html\n\nLast updated $legalDate\n\n${[for (final (h, t) in privacyPolicy) '**$h**\n\n$t'].join('\n\n')}\n');
  }
  const cards = [('shot1.jpg', 'Pim springing off a desert bloom in the dunes', 'One thumb', 'Pim runs by himself. Tap to jump, hold to go higher, keep holding to glide on an open tail.'),
    ('shot5.jpg', 'Pim gliding through a cave of glowing crystals', 'Four lands', 'Saffron Dunes, Mosswood, Glowdeep and Skyloom. Twenty-four levels, each hiding three petals.'),
    ('shot7.jpg', 'Fig running through the dunes at dusk', 'Race the sunset', 'A new road every day. Gather seeds to hold back the dark and run as far as you can.')];
  File('docs/index.html').writeAsStringSync(page('$name | Free Offline Platformer', '', about, '''
<header><img src="banner.png" width="1024" height="500" alt="Pim the jerboa gliding over the dunes on his open tail, beside the Tufftail logo"></header>
<main><h1>Bring back the light, one hop at a time</h1>
<p class="lead">A magpie has stolen the light from the sun lanterns. Pim packs a satchel and runs after it. Tufftail is a free platformer you play with one thumb, fully offline.</p>
<section>${[for (final (f, alt, h, t) in cards) '<figure><img src="$f" width="540" height="960" loading="lazy" alt="$alt"><figcaption><h2>$h</h2><p>$t</p></figcaption></figure>'].join()}</section>
<h2>Come home to the burrow</h2>
<p>Spend your seeds on lanterns, a windmill, a star dome and more, or invite three new runners with talents of their own.</p>
<h2>Nothing in the way</h2>
<p>No ads, no purchases, no account and no data collected. Read the <a href="privacy.html">privacy policy</a>.</p></main>'''));
  File('docs/style.css').writeAsStringSync('''
@font-face{font-family:Fredoka;src:url(Fredoka-SemiBold.ttf);font-weight:600;font-display:swap}
@font-face{font-family:Nunito;src:url(Nunito-ExtraBold.ttf);font-weight:800;font-display:swap}
*{box-sizing:border-box}body{margin:0;background:#fff6e6;color:#5b4456;font:800 18px/1.55 Nunito,system-ui,sans-serif}
h1,h2{font-family:Fredoka,system-ui,sans-serif;font-weight:600;color:#2b1b33;line-height:1.15;text-wrap:balance}h1{font-size:clamp(2rem,5vw,3.2rem);margin:.4em 0 .3em}h2{font-size:1.45rem;margin:1.7em 0 .3em}p{margin:.4em 0;max-width:64ch}
a{color:#146b68}a:focus-visible{outline:3px solid #e8503a;outline-offset:3px}img{display:block;max-width:100%;height:auto}
header{background:#e3a983}header img{width:100%;max-height:70vh;object-fit:cover}main{max-width:1080px;margin:auto;padding:24px 22px 40px}.text{max-width:720px}.lead{font-size:1.2rem}
section{display:grid;grid-template-columns:repeat(auto-fit,minmax(270px,1fr));gap:22px;margin:34px 0}figure{margin:0;background:#fff;border-radius:22px;overflow:hidden;box-shadow:0 4px 14px #7a4b2a2b}figure img{width:100%;height:420px;object-fit:cover;object-position:50% 78%}figcaption{padding:2px 20px 20px}figcaption h2{margin-top:.7em}
footer{display:flex;flex-wrap:wrap;gap:10px 26px;justify-content:center;padding:26px 22px 40px;border-top:2px solid #f0dcc0}
''');
}
