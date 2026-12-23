import http from 'node:http';
import pg from 'pg';
import {validateTicket, validateStatus} from './validation.mjs';
import {RequestError, httpErrorResponse} from './http-errors.mjs';

const pool = new pg.Pool({
  host: process.env.DB_HOST || '127.0.0.1',
  port: Number(process.env.DB_PORT || 5432),
  database: process.env.DB_NAME || 'labdb',
  user: process.env.DB_USER || 'labuser',
  password: process.env.DB_PASSWORD || '',
  max: 3,
  connectionTimeoutMillis: 2500
});
// pg may emit an error on an idle pooled connection when PostgreSQL is stopped.
// An error event without a listener would terminate the Node.js process.
pool.on('error', error => console.error('Ошибка соединения с БД:', error.message));
const company = process.env.COMPANY || 'TechStore';
const variant = process.env.VARIANT || '1.1';
const unitCode = process.env.UNIT_CODE || 'TS-11';
const unitName = process.env.UNIT_NAME || 'Магазин №1';

function reply(res, code, payload) {
  res.writeHead(code, {'Content-Type': 'application/json; charset=utf-8', 'Cache-Control':'no-store'});
  res.end(JSON.stringify(payload));
}

async function jsonBody(req) {
  let body = '';
  for await (const chunk of req) {
    body += chunk;
    if (body.length > 20000) throw new RequestError(413, 'Слишком большое тело запроса');
  }
  try { return JSON.parse(body); }
  catch { throw new RequestError(400, 'Неверный JSON'); }
}

async function handle(req,res) {
  const path = new URL(req.url, 'http://localhost').pathname;
  try {
    if (req.method === 'GET' && path === '/api/health') {
      await pool.query('SELECT 1');
      return reply(res,200,{status:'ok',database:'connected',service:'pm01-tickets'});
    }
    if (req.method === 'GET' && path === '/api/info') {
      return reply(res,200,{company,variant,unit_code:unitCode,unit_name:unitName});
    }
    if (req.method === 'GET' && path === '/api/tickets') {
      const {rows} = await pool.query('SELECT * FROM tickets WHERE company=$1 AND variant=$2 ORDER BY id DESC LIMIT 50',[company,variant]);
      return reply(res,200,{count:rows.length,tickets:rows});
    }
    if (req.method === 'POST' && path === '/api/tickets') {
      const value=await jsonBody(req);
      const error=validateTicket(value);
      if (error) return reply(res,400,{error});
      if (value.unit_code !== unitCode) return reply(res,400,{error:'Код подразделения должен совпадать с личным вариантом'});
      const {rows} = await pool.query(
        'INSERT INTO tickets (company,variant,unit_code,title,category,priority) VALUES ($1,$2,$3,$4,$5,$6) RETURNING *',
        [company,variant,unitCode,value.title.trim(),value.category||'Оборудование',value.priority||'normal']
      );
      return reply(res,201,{ticket:rows[0]});
    }
    const match=path.match(/^\/api\/tickets\/(\d+)\/status$/);
    if (req.method === 'PATCH' && match) {
      const value=await jsonBody(req);
      if (!validateStatus(value?.status)) return reply(res,400,{error:'Допустимо: open, in_progress, resolved'});
      const {rows} = await pool.query('UPDATE tickets SET status=$1 WHERE id=$2 AND company=$3 AND variant=$4 RETURNING *',[value.status,Number(match[1]),company,variant]);
      return rows.length? reply(res,200,{ticket:rows[0]}) : reply(res,404,{error:'Заявка не найдена'});
    }
    return reply(res,404,{error:'Маршрут не найден',path});
  } catch (error) {
    console.error('Ошибка запроса:',error.message);
    const {status, message} = httpErrorResponse(error);
    return reply(res,status,{error:message});
  }
}
http.createServer(handle).listen(Number(process.env.PORT||3000),'0.0.0.0',()=>console.log('API слушает порт 3000'));
