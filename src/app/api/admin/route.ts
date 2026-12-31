import { createHmac, timingSafeEqual } from 'node:crypto';
import { createClient } from '@supabase/supabase-js';
import { NextResponse, type NextRequest } from 'next/server';
import type { Database } from '@/lib/types/database';

// Server-side admin API. The admin panel used to call verify_staff_pin,
// get_admin_orders, search_admin_orders and export_admin_orders_csv straight
// from the browser with the public anon key, which meant anyone holding that
// key could read every order. Those RPCs are now service-role only; the browser
// talks to this route, which checks the staff PIN and sets an httpOnly cookie.

export const runtime = 'nodejs';
export const dynamic = 'force-dynamic';

const COOKIE = 'kys_admin_session';
const SESSION_SECONDS = 12 * 60 * 60;

function admin() {
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const key = process.env.SUPABASE_SERVICE_ROLE_KEY;
  if (!url || !key) return null;
  return createClient<Database>(url, key, {
    auth: { autoRefreshToken: false, persistSession: false },
  });
}

function sign(payload: string, key: string) {
  return createHmac('sha256', key).update(payload).digest('base64url');
}

function makeToken(key: string) {
  const exp = String(Math.floor(Date.now() / 1000) + SESSION_SECONDS);
  return `${exp}.${sign(exp, key)}`;
}

function validToken(token: string | undefined, key: string) {
  if (!token) return false;
  const [exp, mac] = token.split('.');
  if (!exp || !mac || !/^\d+$/.test(exp)) return false;
  if (Number(exp) < Math.floor(Date.now() / 1000)) return false;
  const expected = Buffer.from(sign(exp, key));
  const given = Buffer.from(mac);
  return expected.length === given.length && timingSafeEqual(expected, given);
}

function sameOrigin(req: NextRequest) {
  const origin = req.headers.get('origin');
  if (!origin) return true;
  try {
    return new URL(origin).host === req.headers.get('host');
  } catch {
    return false;
  }
}

export async function POST(req: NextRequest) {
  if (!sameOrigin(req)) {
    return NextResponse.json({ error: 'Forbidden' }, { status: 403 });
  }
  const key = process.env.SUPABASE_SERVICE_ROLE_KEY;
  const supabase = admin();
  if (!key || !supabase) {
    return NextResponse.json(
      { error: 'Server not configured' },
      { status: 500 }
    );
  }

  let body: { action?: string; pin?: string; query?: string };
  try {
    body = await req.json();
  } catch {
    return NextResponse.json({ error: 'Invalid request' }, { status: 400 });
  }

  if (body.action === 'logout') {
    const res = NextResponse.json({ ok: true });
    res.cookies.set(COOKIE, '', { httpOnly: true, path: '/', maxAge: 0 });
    return res;
  }

  if (body.action === 'verify') {
    const pin = typeof body.pin === 'string' ? body.pin : '';
    if (!pin || pin.length > 64) {
      return NextResponse.json({ ok: false }, { status: 400 });
    }
    const { data, error } = await supabase.rpc('verify_staff_pin', {
      p_pin: pin,
    });
    if (error) {
      console.error('verify_staff_pin failed:', error.message);
      return NextResponse.json({ error: 'Auth failed' }, { status: 500 });
    }
    if (data !== true) return NextResponse.json({ ok: false });
    const res = NextResponse.json({ ok: true });
    res.cookies.set(COOKIE, makeToken(key), {
      httpOnly: true,
      secure: process.env.NODE_ENV === 'production',
      sameSite: 'strict',
      path: '/',
      maxAge: SESSION_SECONDS,
    });
    return res;
  }

  if (!validToken(req.cookies.get(COOKIE)?.value, key)) {
    return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
  }

  if (body.action === 'session') {
    return NextResponse.json({ ok: true });
  }

  if (body.action === 'orders') {
    const { data, error } = await supabase.rpc('get_admin_orders');
    if (error)
      return NextResponse.json({ error: error.message }, { status: 500 });
    return NextResponse.json({ data: data ?? [] });
  }

  if (body.action === 'search') {
    const query =
      typeof body.query === 'string' ? body.query.trim().slice(0, 200) : '';
    if (!query) {
      const { data, error } = await supabase.rpc('get_admin_orders');
      if (error)
        return NextResponse.json({ error: error.message }, { status: 500 });
      return NextResponse.json({ data: data ?? [] });
    }
    const { data, error } = await supabase.rpc('search_admin_orders', {
      p_search_query: query,
    });
    if (error)
      return NextResponse.json({ error: error.message }, { status: 500 });
    return NextResponse.json({ data: data ?? [] });
  }

  if (body.action === 'export') {
    const { data, error } = await supabase.rpc('export_admin_orders_csv');
    if (error)
      return NextResponse.json({ error: error.message }, { status: 500 });
    return NextResponse.json({ data: data ?? [] });
  }

  return NextResponse.json({ error: 'Unknown action' }, { status: 400 });
}
