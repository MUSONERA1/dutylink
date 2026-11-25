import { createContext, useContext, useEffect, useMemo, useState, type ReactNode } from 'react';
import type { Session } from '@supabase/supabase-js';
import { getSupabase } from '../supabase';

interface AuthValue {
  session: Session | null;
  /** False until the stored session has been read. */
  ready: boolean;
  signInWithPassword(email: string, password: string): Promise<void>;
  sendOtp(phone: string): Promise<void>;
  verifyOtp(phone: string, code: string): Promise<void>;
  signOut(): Promise<void>;
}

const AuthContext = createContext<AuthValue | null>(null);

export function AuthProvider({ children }: { children: ReactNode }) {
  const [session, setSession] = useState<Session | null>(null);
  const [ready, setReady] = useState(false);

  useEffect(() => {
    const auth = getSupabase().auth;
    let live = true;
    void auth.getSession().then(({ data }) => {
      if (live) {
        setSession(data.session);
        setReady(true);
      }
    });
    const { data } = auth.onAuthStateChange((_event, next) => setSession(next));
    return () => {
      live = false;
      data.subscription.unsubscribe();
    };
  }, []);

  const value = useMemo<AuthValue>(
    () => ({
      session,
      ready,
      async signInWithPassword(email, password) {
        const { error } = await getSupabase().auth.signInWithPassword({ email, password });
        if (error) throw error;
      },
      async sendOtp(phone) {
        const { error } = await getSupabase().auth.signInWithOtp({ phone });
        if (error) throw error;
      },
      async verifyOtp(phone, code) {
        const { error } = await getSupabase().auth.verifyOtp({ phone, token: code, type: 'sms' });
        if (error) throw error;
      },
      async signOut() {
        await getSupabase().auth.signOut();
      },
    }),
    [session, ready],
  );
  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export function useAuth(): AuthValue {
  const v = useContext(AuthContext);
  if (!v) throw new Error('useAuth needs <AuthProvider>');
  return v;
}
