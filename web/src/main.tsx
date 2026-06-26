import React from 'react';
import ReactDOM from 'react-dom/client';
import { VisibilityProvider } from './providers/VisibilityProvider';
import { TooltipProvider } from './components/ui/tooltip';
import App from './components/App';
import { TeamTagDui } from './components/TeamTagDui';
import { isEnvBrowser } from './utils/misc';
import './index.css';

const params = new URLSearchParams(window.location.search);
const duiView = params.get('dui');
const isTeamTagDui = duiView === 'teamtag';

if (isTeamTagDui) {
  document.documentElement.classList.add("team-tag-dui");
  document.body.classList.add("team-tag-dui-body");
  if (isEnvBrowser()) {
    document.body.classList.add("team-tag-dui-preview");
  }
} else if (isEnvBrowser()) {
  document.body.classList.add('nui-dev');
} else {
  document.documentElement.classList.add('nui-game');
}

if (duiView === 'teamtag') {
  const teamTagRoot = document.getElementById('team-tag-root');
  if (teamTagRoot) {
    ReactDOM.createRoot(teamTagRoot).render(
      <React.StrictMode>
        <TeamTagDui />
      </React.StrictMode>,
    );
  }
} else {
  const appRoot = document.getElementById('root');
  if (appRoot) {
    ReactDOM.createRoot(appRoot).render(
      <React.StrictMode>
        <VisibilityProvider>
          <TooltipProvider>
            <App />
          </TooltipProvider>
        </VisibilityProvider>
      </React.StrictMode>,
    );
  }
}
