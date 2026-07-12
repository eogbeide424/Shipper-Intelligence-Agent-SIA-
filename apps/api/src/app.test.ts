import {afterAll,describe,expect,it} from 'vitest';import request from 'supertest';import {createApp,prisma} from './app.js';
describe('API',()=>{it('serves health without booking side effects',async()=>{const response=await request(createApp()).get('/health');expect(response.status).toBe(200);expect(response.body).toEqual({status:'ok'})})});afterAll(()=>prisma.$disconnect());
