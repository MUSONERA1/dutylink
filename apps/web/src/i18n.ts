import i18n from 'i18next';
import { initReactI18next } from 'react-i18next';
import en from './locales/en.json';
import fr from './locales/fr.json';
import rw from './locales/rw.json';

export const LANGUAGES = [
  { code: 'en', label: 'English' },
  { code: 'fr', label: 'Français' },
  { code: 'rw', label: 'Ikinyarwanda' },
] as const;

const KEY = 'dutylink.lang';

function remembered(): string {
  try {
    const v = localStorage.getItem(KEY);
    if (v && LANGUAGES.some((l) => l.code === v)) return v;
  } catch {
    /* private window */
  }
  return 'en';
}

/** Texts without a translation show in English. */
void i18n.use(initReactI18next).init({
  resources: { en: { translation: en }, fr: { translation: fr }, rw: { translation: rw } },
  lng: remembered(),
  fallbackLng: 'en',
  interpolation: { escapeValue: false },
});

export function chooseLanguage(code: string) {
  void i18n.changeLanguage(code);
  try {
    localStorage.setItem(KEY, code);
  } catch {
    /* not remembered */
  }
}

export default i18n;
