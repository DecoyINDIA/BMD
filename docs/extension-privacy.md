# BMD browser extension privacy policy

Last updated: December 1, 2026

The BMD browser extension connects your browser to the Black Marlin Downloader (BMD) application. It handles information on your device to identify downloads and send them to BMD.

## Information the extension handles

- Download addresses, redirects, the referring page, file details and browser identification, to send downloads to BMD.
- Cookies for the relevant site, so BMD can download files that require your signed-in session. Cookies may contain authentication information.
- Submitted form data, temporarily in memory, so BMD can reproduce a form-based download. Form data can contain personal or other sensitive information. The extension retains it for at most two minutes.
- Page addresses, titles, links and media request addresses to identify and send links and media that you choose to download. It briefly observes Alt-clicks to leave those downloads in the browser.
- Browser proxy settings only if you turn on the option to send downloads through the browser's proxy or VPN extension.
- Extension settings and connection information in browser storage, including the positions of video buttons. If you pair another BMD instance, the extension stores its address and pairing token there.

## Use and sharing

The extension sends download information to the BMD application on your computer through native messaging. If you explicitly pair another BMD instance, it sends the requested download URL to that instance over HTTPS. BMD then contacts the download server and may send it the cookies, referrer and other information needed for the download. The extension may also request media resources from the originating website to inspect them; those websites receive the requests and any applicable browser credentials. If you enable the proxy option, the proxy service can see traffic sent through it.

The extension does not send this information to the BMD publisher for analytics or advertising, and does not sell it. Its use and transfer of information complies with the Chrome Web Store User Data Policy, including its Limited Use requirements.

## Retention and choices

Temporary request and form information is kept in memory for the periods needed for download handling. Settings and pairing information remain in browser storage until changed, unpaired, cleared or the extension is removed. The BMD app may separately retain downloads and settings on your device; its uninstall process offers to remove its data. You can pause browser capture, turn off proxy integration, unpair a remote instance, or remove the extension in your browser.

## Contact and changes

For questions, contact [info@xolver.in](mailto:info@xolver.in) or open an [issue](https://github.com/DecoyINDIA/BMD/issues). Changes to this policy will be reflected on this page.

