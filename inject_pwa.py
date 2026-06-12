content = open('C:/Users/SARJEEL/Desktop/PeakMomentum/app.html', encoding='utf-8').read()

pwa = (
    '<link rel="manifest" href="/manifest.json"/>\n'
    '<meta name="theme-color" content="#ff906a"/>\n'
    '<meta name="apple-mobile-web-app-capable" content="yes"/>\n'
    '<meta name="apple-mobile-web-app-status-bar-style" content="black-translucent"/>\n'
    '<meta name="apple-mobile-web-app-title" content="PeakMomentum"/>\n'
    '<link rel="apple-touch-icon" href="/icon-192.png"/>\n'
)

sw = '<script>if("serviceWorker"in navigator){navigator.serviceWorker.register("/sw.js")}</script>'

content = content.replace('<script src="https://cdn.tailwindcss.com', pwa + '<script src="https://cdn.tailwindcss.com', 1)
content = content.replace('</body></html>', sw + '</body></html>')

open('C:/Users/SARJEEL/Desktop/PeakMomentum/app.html', 'w', encoding='utf-8').write(content)
print('Done! PWA ready.')
