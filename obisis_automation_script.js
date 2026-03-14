// ==UserScript==
// @name         OBISIS Automation
// @namespace    http://tampermonkey.net/
// @version      1.1
// @description  Automate course selection on OBISIS with Phase 1/2 logic, sound, and screenshotting.
// @author       Antigravity
// @match        https://obisis2.erciyes.edu.tr/Default.aspx?tabInd=1&tabNo=2*
// @grant        GM_setValue
// @grant        GM_getValue
// @require      https://html2canvas.hertzen.com/dist/html2canvas.min.js
// ==/UserScript==

(function () {
    'use strict';

    // --- Configuration & State ---
    const STORAGE_KEY_ENABLED = 'obisis_auto_enabled';
    const STORAGE_KEY_BLACKLIST = 'obisis_blacklisted_ids';

    function isEnabled() {
        return localStorage.getItem(STORAGE_KEY_ENABLED) === 'true';
    }

    function setEnabled(state) {
        localStorage.setItem(STORAGE_KEY_ENABLED, state);
        updateUI();
        if (state) startAutomation();
    }

    function getBlacklist() {
        try {
            return JSON.parse(localStorage.getItem(STORAGE_KEY_BLACKLIST) || '[]');
        } catch (e) {
            return [];
        }
    }

    function addToBlacklist(id) {
        const list = getBlacklist();
        if (!list.includes(id)) {
            list.push(id);
            localStorage.setItem(STORAGE_KEY_BLACKLIST, JSON.stringify(list));
            console.log(`[OBISIS] Added to blacklist: ${id}`);
        }
    }

    function clearBlacklist() {
        localStorage.removeItem(STORAGE_KEY_BLACKLIST);
        console.log('[OBISIS] Blacklist cleared.');
        alert('Memory cleared!');
    }

    // --- Sound ---
    function playAlertSound() {
        const ctx = new (window.AudioContext || window.webkitAudioContext)();
        const osc = ctx.createOscillator();
        const gain = ctx.createGain();

        osc.connect(gain);
        gain.connect(ctx.destination);

        osc.type = 'sawtooth';
        osc.frequency.setValueAtTime(440, ctx.currentTime); // A4
        osc.frequency.setValueAtTime(880, ctx.currentTime + 0.1); // A5
        gain.gain.setValueAtTime(0.5, ctx.currentTime);

        osc.start();
        osc.stop(ctx.currentTime + 0.5);
    }

    // --- UI Construction ---
    function setupUI() {
        const container = document.createElement('div');
        container.style.position = 'fixed';
        container.style.top = '10px';
        container.style.right = '10px';
        container.style.zIndex = '10000';
        container.style.display = 'flex';
        container.style.gap = '10px';
        container.style.padding = '10px';
        container.style.background = 'rgba(0, 0, 0, 0.7)';
        container.style.borderRadius = '5px';

        // Toggle Button
        const toggleBtn = document.createElement('button');
        toggleBtn.id = 'obisis-toggle-btn';
        toggleBtn.style.padding = '8px 16px';
        toggleBtn.style.fontWeight = 'bold';
        toggleBtn.style.cursor = 'pointer';
        toggleBtn.style.border = 'none';
        toggleBtn.style.borderRadius = '4px';
        toggleBtn.onclick = () => setEnabled(!isEnabled());

        // Reset Button
        const resetBtn = document.createElement('button');
        resetBtn.innerText = 'Reset Memory';
        resetBtn.style.padding = '8px 16px';
        resetBtn.style.fontWeight = 'bold';
        resetBtn.style.cursor = 'pointer';
        resetBtn.style.background = '#FF9800';
        resetBtn.style.color = 'white';
        resetBtn.style.border = 'none';
        resetBtn.style.borderRadius = '4px';
        resetBtn.onclick = clearBlacklist;

        container.appendChild(toggleBtn);
        container.appendChild(resetBtn);
        document.body.appendChild(container);

        updateUI();
    }

    function updateUI() {
        const btn = document.getElementById('obisis-toggle-btn');
        if (btn) {
            const enabled = isEnabled();
            btn.innerText = enabled ? 'RUNNING (Stop)' : 'STOPPED (Start)';
            btn.style.background = enabled ? '#4CAF50' : '#F44336';
            btn.style.color = 'white';
        }
    }

    // --- Main Logic ---
    async function startAutomation() {
        console.log('[OBISIS] Automation check started...');

        // 1. Identify Buttons
        const buttons = Array.from(document.querySelectorAll("input[type='button'][value=' < ']"));
        const blacklist = getBlacklist();

        // 2. Identify Phase 1 Target (Strict Include "SEÇMELİ DERSLER")
        const phase1Target = buttons.find(b => {
            const text = b.parentElement.parentElement.innerText;
            return text.includes("SEÇMELİ DERSLER");
        });

        if (phase1Target) {
            console.log('[OBISIS] Phase 1 matches found. Clicking...');
            // Note: Phase 1 does not use blacklist as per user priority instructions,
            // Assuming "SEÇMELİ DERSLER" is always the top priority if present.
            phase1Target.click();
            return;
        }

        // 3. Identify Phase 2 Targets (Not "DERİN ÖĞRENMEYE GİRİŞ", not in blacklist)
        const phase2Candidates = buttons.filter(b => {
            const text = b.parentElement.parentElement.innerText;
            // Use text as unique ID (assuming row text is unique enough)
            const id = text.trim();
            return !text.includes("DERİN ÖĞRENMEYE GİRİŞ") && !blacklist.includes(id);
        });

        if (phase2Candidates.length > 0) {
            const bestCandidate = phase2Candidates[0];
            const candidateId = bestCandidate.parentElement.parentElement.innerText.trim();

            console.log(`[OBISIS] Phase 2 candidate found: ${candidateId}`);

            // A. Play Sound
            playAlertSound();

            // B. Screenshot & Download
            try {
                // Wait a moment for rendering if needed
                await new Promise(r => setTimeout(r, 200));
                const canvas = await html2canvas(document.body);
                const dataUrl = canvas.toDataURL("image/png");

                const link = document.createElement('a');
                link.download = `obisis_capture_${Date.now()}.png`;
                link.href = dataUrl;
                document.body.appendChild(link);
                link.click();
                document.body.removeChild(link);

                // Small delay to ensure download starts before navigation
                await new Promise(r => setTimeout(r, 1000));
            } catch (err) {
                console.error('[OBISIS] Screenshot failed:', err);
            }

            // C. Add to blacklist (so we skip it next time if it fails)
            addToBlacklist(candidateId);

            // D. Click
            // Check if we are still enabled before clicking
            if (isEnabled()) {
                bestCandidate.click();
            }
            return;
        }

        // 4. Default Action: "Ders Listesine Dön" or wait
        const backButton = document.querySelector("input[value='Ders Listesine Dön']");
        if (backButton) {
            console.log('[OBISIS] No valid targets. Clicking "Ders Listesine Dön"...');
            backButton.click();
        } else {
            console.log('[OBISIS] No targets and no back button.');
            // Optional: Reload page to refresh list if stuck?
            // setTimeout(() => window.location.reload(), 3000);
        }
    }

    // --- Initialization ---
    window.addEventListener('load', () => {
        setupUI();
        if (isEnabled()) {
            // Wait 1.5s to be safe
            setTimeout(startAutomation, 1500);
        }
    });

})();
