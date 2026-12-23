import test from 'node:test';
import assert from 'node:assert/strict';
import {RequestError, httpErrorResponse} from './http-errors.mjs';

test('ошибки запроса сохраняют HTTP 400 и 413', () => {
  for (const status of [400, 413]) {
    assert.deepEqual(httpErrorResponse(new RequestError(status, 'Учебная ошибка')),
      {status, message: 'Учебная ошибка'});
  }
});

test('SQLSTATE и ошибки сокетов не являются HTTP-статусами', () => {
  for (const code of ['42P01', '23505', '57P01', 'ECONNREFUSED', 400, undefined]) {
    const error = Object.assign(new Error('Внутренние сведения БД'), {code});
    assert.deepEqual(httpErrorResponse(error), {status: 500, message: 'Ошибка сервера'});
  }
});
