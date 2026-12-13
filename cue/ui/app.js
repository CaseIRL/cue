/*
    Notes:
    Entry point. Import each UI here; each one registers its own messages with the router.
*/

import './js/core/Router.js';
import './js/surfaces/Radial.js';
import './js/surfaces/TextUI.js';
import './js/surfaces/Notify.js';
import './js/surfaces/Progress.js';
import './js/surfaces/SkillCheck.js';
import './js/surfaces/Dialogue.js';
import './js/surfaces/Tracker.js';

// browser preview
if (typeof GetParentResourceName !== 'function') import('./dev/dev.js');