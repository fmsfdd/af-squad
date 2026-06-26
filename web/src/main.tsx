import React from 'react';
import ReactDOM from 'react-dom/client';
import { VisibilityProvider } from './providers/VisibilityProvider';
import { TooltipProvider } from './components/ui/tooltip';
import App from './components/App';
import { TeamTagDui } from './components/TeamTagDui';
import { isEnvBrowser } from './utils/misc';
import './index.css';

if (isEnvBrowser()) {
  document.body.classList.add('nui-dev');
}

const params = new URLSearchParams(window.location.search);
const duiView = params.get('dui');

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
