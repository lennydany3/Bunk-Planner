import { legalPages } from '@/lib/site';

export function LegalLinks() {
  return legalPages.map(({ path, name }) => <a key={path} href={path}>{name}</a>);
}
