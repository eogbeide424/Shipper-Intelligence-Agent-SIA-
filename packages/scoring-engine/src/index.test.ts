// @ts-nocheck
import { describe, expect, it } from 'vitest';
import { evaluate, type ScoreInput } from './index.js';

const base: ScoreInput = {
  load: { rate: 1350, loadedMiles: 320, originDeadheadMiles: 25, weightLbs: 2000, linearFeet: 8, commodity: 'General', stackable: true, equipmentType: '26ft_box_truck' },
  vehicle: { maxPayloadLbs: 15000, maxLinearFeet: 26, mpg: 8, truckType: '26ft_box_truck', hasLiftgate: true, hasPalletJack: true },
  driver: {}, state: { availablePayloadLbs: 15000, availableLinearFeet: 26, maxDeadheadMiles: 150 }, broker: { score: 75 }, marketRatePerMile: 2.65,
};
const run = (x: Partial<ScoreInput['load']> = {}, root: Partial<ScoreInput> = {}) => evaluate({ ...base, ...root, load: { ...base.load, ...x } });

describe('dispatch scoring', () => {
  it('rejects overweight', () => expect(run({ weightLbs: 15001 }).eligible).toBe(false));
  it('rejects over-length', () => expect(run({ linearFeet: 27 }).eligible).toBe(false));
  it('rejects equipment mismatch', () => expect(run({ equipmentType: 'dry_van' }).eligible).toBe(false));
  it('rewards high and penalizes low RPM', () => expect(run().market.rpmPremiumPercent).toBeGreaterThan(run({ rate: 500 }).market.rpmPremiumPercent));
  it('rewards light weight and low linear feet',()=>expect(run().capacity.remainingCapacityScore).toBeGreaterThan(run({weightLbs:12000,linearFeet:22}).capacity.remainingCapacityScore));
  it('synergy needs all dimensions',()=>expect(run().bonuses.efficiencySynergyBonus).toBeGreaterThan(run({weightLbs:14000}).bonuses.efficiencySynergyBonus));
  it('caps unknown dimensions',()=>expect(run({weightLbs:null,linearFeet:null}).bonuses.efficiencySynergyBonus).toBeLessThanOrEqual(4));
  it('gives non-stackable no empty-space bonus',()=>expect(run({stackable:false}).capacity.remainingCapacityScore).toBe(0));
  it('poor short load does not beat profitable load',()=>expect(run({rate:100,loadedMiles:80}).finalScore).toBeLessThan(run().finalScore));
  it('all-mile RPM includes deadhead',()=>expect(run().economics.allMilesRPM).toBeLessThan(run().economics.loadedRPM));
  it('uses decimal-safe currency',()=>expect(Number.isInteger(run({rate:1000.1,loadedMiles:333}).economics.estimatedNet*100)).toBe(true));
  it('clamps final score',()=>expect(run({}, {signals:{dedicatedLaneBonus:1000}}).finalScore).toBe(100));
  it('explanation matches utilization',()=>expect(run().explanation.join(' ')).toContain('13.3%'));
  it('ranks required Load A above Load B', () => {const a=run();const b=run({ rate: 1600, loadedMiles: 610, weightLbs: 11000, linearFeet: 22, stackable: false });expect(a.finalScore).toBeGreaterThan(b.finalScore);expect(a.components.marketPremiumScore).toBeGreaterThan(b.components.marketPremiumScore);expect(a.capacity.remainingCapacityScore).toBeGreaterThan(b.capacity.remainingCapacityScore);});
});
