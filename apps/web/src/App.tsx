import { NavLink, Navigate, Route, Routes } from 'react-router-dom';
import { ApiStatus } from './ApiStatus';
import { isConfigured } from './supabase';

const sections = [
  { path: 'schedules', label: 'Schedules', text: 'Build, review and share duty schedules here.' },
  { path: 'posts', label: 'Posts', text: 'Posts, shifts and routines will appear here.' },
  { path: 'members', label: 'Members', text: 'Members, roles and requests will appear here.' },
  { path: 'settings', label: 'Settings', text: 'Group and account settings will appear here.' },
];

export function App() {
  if (!isConfigured) {
    return (
      <main className="page">
        <h1>Supabase is not configured</h1>
        <p>
          Copy <code>apps/web/.env.example</code> to <code>apps/web/.env</code>, fill in your
          project URL and anon key, then restart <code>pnpm dev:web</code>.
        </p>
      </main>
    );
  }

  return (
    <div className="layout">
      <nav aria-label="Main">
        <h2>DutyLink</h2>
        {sections.map((s) => (
          <NavLink key={s.path} to={`/${s.path}`}>
            {s.label}
          </NavLink>
        ))}
      </nav>
      <main className="page">
        <Routes>
          <Route path="/" element={<Navigate to="/schedules" replace />} />
          {sections.map((s) => (
            <Route
              key={s.path}
              path={`/${s.path}`}
              element={
                <>
                  <h1>{s.label}</h1>
                  <p>{s.text}</p>
                  <ApiStatus />
                </>
              }
            />
          ))}
        </Routes>
      </main>
    </div>
  );
}
