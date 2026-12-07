// firefox/user.js: Firefox hardened without friction.
//
// scripts/setup-firefox.sh copies this file, unchanged, into your Firefox
// profile. Firefox reads it at every start, and a pref set here wins over Settings
// and about:config. To give a pref back to Settings: delete its line here, rerun
// the script, restart Firefox.
//
// What this deliberately does NOT do (the friction you asked to avoid):
//   - it keeps cookies and history, so you stay logged in;
//   - it restores your tabs at every start;
//   - it does not turn on resistFingerprinting (RFP), which breaks sites, time
//     zones and dark mode. Firefox's own fingerprinting protection (FPP) is on
//     instead: it blurs the same signals with almost no breakage.

// ====== Sessions: tabs come back ======
user_pref("browser.startup.page", 3);                          // restore the previous session

// ====== Downloads: ask where, every time ======
user_pref("browser.download.useDownloadDir", false);           // "Always ask you where to save files"
user_pref("browser.download.always_ask_before_handling_new_types", true);

// ====== Tracking and fingerprinting ======
user_pref("browser.contentblocking.category", "strict");      // Enhanced Tracking Protection: Strict
user_pref("privacy.fingerprintingProtection", true);           // FPP in normal windows, not only private ones
user_pref("privacy.globalprivacycontrol.enabled", true);       // GPC: "do not sell or share my data"

// ====== HTTPS and DNS ======
user_pref("dom.security.https_only_mode", true);               // HTTPS everywhere; it asks before plain HTTP
// DNS: the system's, like every other app (mode 5 = Firefox's own DNS over HTTPS off).
// With Tailscale's DNS on, the system asks your AdGuards, which already use encrypted
// DNS upstream; Firefox's own DoH would add nothing but would bypass them, so your
// homelab names would not resolve. Cost: no Encrypted Client Hello, which Firefox
// enables only with its own DoH. The empty exclusion list clears what older versions
// of setup-firefox.sh wrote into the profile.
user_pref("network.trr.mode", 5);
user_pref("network.trr.excluded-domains", "");

// ====== Telemetry, studies, sponsored content ======
user_pref("datareporting.healthreport.uploadEnabled", false);
user_pref("datareporting.policy.dataSubmissionEnabled", false);
user_pref("datareporting.usage.uploadEnabled", false);
user_pref("app.shield.optoutstudies.enabled", false);
user_pref("browser.discovery.enabled", false);
user_pref("browser.newtabpage.activity-stream.telemetry", false);
user_pref("browser.newtabpage.activity-stream.showSponsored", false);
user_pref("browser.newtabpage.activity-stream.showSponsoredTopSites", false);
user_pref("browser.urlbar.suggest.quicksuggest.sponsored", false);
user_pref("browser.urlbar.suggest.quicksuggest.nonsponsored", false);

// ====== Passwords and cards: Proton Pass does this, once, everywhere ======
user_pref("signon.rememberSignons", false);
user_pref("extensions.formautofill.creditCards.enabled", false);

// ====== A quieter browser ======
user_pref("browser.ml.chat.enabled", false);                   // no AI chatbot sidebar
user_pref("browser.aboutConfig.showWarning", false);
