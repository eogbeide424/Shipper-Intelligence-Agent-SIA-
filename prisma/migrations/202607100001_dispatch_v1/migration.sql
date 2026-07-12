-- CreateSchema
CREATE SCHEMA IF NOT EXISTS "public";

-- CreateEnum
CREATE TYPE "LoadStatus" AS ENUM ('AVAILABLE', 'EVALUATED', 'BOOKED', 'IN_TRANSIT', 'DELIVERED', 'CANCELLED');

-- CreateEnum
CREATE TYPE "AssignmentStatus" AS ENUM ('PROPOSED', 'APPROVED', 'REJECTED', 'ACTIVE', 'COMPLETE');

-- CreateTable
CREATE TABLE "User" (
    "id" TEXT NOT NULL,
    "email" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "role" TEXT NOT NULL DEFAULT 'ADMIN',
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "User_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "Driver" (
    "id" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "email" TEXT,
    "phone" TEXT,
    "active" BOOLEAN NOT NULL DEFAULT true,
    "hazmatApproved" BOOLEAN NOT NULL DEFAULT false,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "Driver_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "Vehicle" (
    "id" TEXT NOT NULL,
    "unitNumber" TEXT NOT NULL,
    "truckType" TEXT NOT NULL,
    "maxPayloadLbs" INTEGER NOT NULL,
    "maxLinearFeet" DECIMAL(6,2) NOT NULL,
    "maxPallets" INTEGER NOT NULL,
    "mpg" DECIMAL(6,2) NOT NULL,
    "fuelTankGallons" DECIMAL(7,2) NOT NULL,
    "active" BOOLEAN NOT NULL DEFAULT true,
    "hazmatApproved" BOOLEAN NOT NULL DEFAULT false,
    "hasLiftgate" BOOLEAN NOT NULL DEFAULT true,
    "hasPalletJack" BOOLEAN NOT NULL DEFAULT true,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "Vehicle_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "DriverState" (
    "id" TEXT NOT NULL,
    "driverId" TEXT NOT NULL,
    "vehicleId" TEXT NOT NULL,
    "city" TEXT NOT NULL,
    "state" TEXT NOT NULL,
    "latitude" DECIMAL(9,6),
    "longitude" DECIMAL(9,6),
    "status" TEXT NOT NULL,
    "availablePayloadLbs" INTEGER NOT NULL,
    "availableLinearFeet" DECIMAL(6,2) NOT NULL,
    "availablePallets" INTEGER NOT NULL,
    "nextAvailableAt" TIMESTAMP(3) NOT NULL,
    "preferredRegions" TEXT[],
    "statesToAvoid" TEXT[],
    "maxDeadheadMiles" INTEGER NOT NULL,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "DriverState_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "Broker" (
    "id" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "mcNumber" TEXT NOT NULL,
    "status" TEXT NOT NULL DEFAULT 'ACTIVE',
    "score" DECIMAL(5,2) NOT NULL DEFAULT 60,
    "cancellationRate" DECIMAL(5,4) NOT NULL DEFAULT 0,
    "paymentDays" INTEGER,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "Broker_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "BrokerContact" (
    "id" TEXT NOT NULL,
    "brokerId" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "email" TEXT,
    "phone" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "BrokerContact_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "BrokerInteraction" (
    "id" TEXT NOT NULL,
    "brokerId" TEXT NOT NULL,
    "type" TEXT NOT NULL,
    "notes" TEXT NOT NULL,
    "negotiatedIncrease" DECIMAL(12,2),
    "occurredAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "BrokerInteraction_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "Load" (
    "id" TEXT NOT NULL,
    "externalLoadId" TEXT NOT NULL,
    "source" TEXT NOT NULL,
    "brokerId" TEXT,
    "equipmentType" TEXT NOT NULL,
    "commodity" TEXT,
    "originCity" TEXT NOT NULL,
    "originState" TEXT NOT NULL,
    "originPostalCode" TEXT,
    "destinationCity" TEXT NOT NULL,
    "destinationState" TEXT NOT NULL,
    "destinationPostalCode" TEXT,
    "pickupStart" TIMESTAMP(3) NOT NULL,
    "pickupEnd" TIMESTAMP(3) NOT NULL,
    "deliveryStart" TIMESTAMP(3) NOT NULL,
    "deliveryEnd" TIMESTAMP(3) NOT NULL,
    "loadedMiles" INTEGER NOT NULL,
    "originDeadheadMiles" INTEGER NOT NULL DEFAULT 0,
    "estimatedReloadDeadheadMiles" INTEGER NOT NULL DEFAULT 0,
    "rate" DECIMAL(12,2) NOT NULL,
    "weightLbs" INTEGER,
    "linearFeet" DECIMAL(6,2),
    "palletCount" INTEGER,
    "lengthInches" DECIMAL(8,2),
    "widthInches" DECIMAL(8,2),
    "heightInches" DECIMAL(8,2),
    "stackable" BOOLEAN,
    "hazmat" BOOLEAN NOT NULL DEFAULT false,
    "requiresLiftgate" BOOLEAN NOT NULL DEFAULT false,
    "requiresPalletJack" BOOLEAN NOT NULL DEFAULT false,
    "marketRatePerMile" DECIMAL(8,4),
    "status" "LoadStatus" NOT NULL DEFAULT 'AVAILABLE',
    "rawPayload" JSONB,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "Load_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "LoadScore" (
    "id" TEXT NOT NULL,
    "loadId" TEXT NOT NULL,
    "finalScore" DECIMAL(5,2) NOT NULL,
    "decision" TEXT NOT NULL,
    "eligible" BOOLEAN NOT NULL,
    "economics" JSONB NOT NULL,
    "capacity" JSONB NOT NULL,
    "market" JSONB NOT NULL,
    "bonuses" JSONB NOT NULL,
    "penalties" JSONB NOT NULL,
    "explanation" JSONB NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "LoadScore_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "LoadScoreComponent" (
    "id" TEXT NOT NULL,
    "loadScoreId" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "rawValue" DECIMAL(12,4) NOT NULL,
    "weightedValue" DECIMAL(12,4) NOT NULL,

    CONSTRAINT "LoadScoreComponent_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "Assignment" (
    "id" TEXT NOT NULL,
    "loadId" TEXT NOT NULL,
    "driverId" TEXT NOT NULL,
    "vehicleId" TEXT NOT NULL,
    "status" "AssignmentStatus" NOT NULL DEFAULT 'PROPOSED',
    "approvedByUserId" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "Assignment_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "Expense" (
    "id" TEXT NOT NULL,
    "assignmentId" TEXT NOT NULL,
    "type" TEXT NOT NULL,
    "amount" DECIMAL(12,2) NOT NULL,
    "notes" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "Expense_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "Payout" (
    "id" TEXT NOT NULL,
    "assignmentId" TEXT NOT NULL,
    "type" TEXT NOT NULL,
    "amount" DECIMAL(12,2) NOT NULL,
    "paidAt" TIMESTAMP(3),
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "Payout_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "LanePattern" (
    "id" TEXT NOT NULL,
    "originKey" TEXT NOT NULL,
    "destinationKey" TEXT NOT NULL,
    "occurrences30Days" INTEGER NOT NULL DEFAULT 0,
    "averageFinalScore" DECIMAL(5,2) NOT NULL DEFAULT 0,
    "averageNet" DECIMAL(12,2) NOT NULL DEFAULT 0,
    "reloadScore" DECIMAL(5,2) NOT NULL DEFAULT 50,
    "dedicatedPotential" BOOLEAN NOT NULL DEFAULT false,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "LanePattern_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "BrokerLanePattern" (
    "id" TEXT NOT NULL,
    "brokerId" TEXT NOT NULL,
    "lanePatternId" TEXT NOT NULL,
    "occurrences30Days" INTEGER NOT NULL DEFAULT 0,
    "averageBookedRpm" DECIMAL(8,4) NOT NULL DEFAULT 0,
    "averageNegotiatedIncrease" DECIMAL(12,2) NOT NULL DEFAULT 0,
    "cancellationRate" DECIMAL(5,4) NOT NULL DEFAULT 0,
    "averageNet" DECIMAL(12,2) NOT NULL DEFAULT 0,
    "dedicatedPotential" BOOLEAN NOT NULL DEFAULT false,

    CONSTRAINT "BrokerLanePattern_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "Document" (
    "id" TEXT NOT NULL,
    "loadId" TEXT,
    "type" TEXT NOT NULL,
    "fileName" TEXT NOT NULL,
    "storageKey" TEXT NOT NULL,
    "mimeType" TEXT,
    "metadata" JSONB,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "Document_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "SystemSetting" (
    "id" TEXT NOT NULL,
    "key" TEXT NOT NULL,
    "value" JSONB NOT NULL,
    "description" TEXT,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "SystemSetting_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "MarketRateSnapshot" (
    "id" TEXT NOT NULL,
    "originKey" TEXT NOT NULL,
    "destinationKey" TEXT NOT NULL,
    "equipmentType" TEXT NOT NULL,
    "marketRatePerMile" DECIMAL(8,4) NOT NULL,
    "source" TEXT NOT NULL,
    "observedAt" TIMESTAMP(3) NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "MarketRateSnapshot_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "User_email_key" ON "User"("email");

-- CreateIndex
CREATE UNIQUE INDEX "Vehicle_unitNumber_key" ON "Vehicle"("unitNumber");

-- CreateIndex
CREATE UNIQUE INDEX "DriverState_driverId_key" ON "DriverState"("driverId");

-- CreateIndex
CREATE UNIQUE INDEX "Broker_mcNumber_key" ON "Broker"("mcNumber");

-- CreateIndex
CREATE INDEX "Load_status_pickupStart_idx" ON "Load"("status", "pickupStart");

-- CreateIndex
CREATE UNIQUE INDEX "Load_source_externalLoadId_key" ON "Load"("source", "externalLoadId");

-- CreateIndex
CREATE INDEX "LoadScore_loadId_createdAt_idx" ON "LoadScore"("loadId", "createdAt");

-- CreateIndex
CREATE UNIQUE INDEX "LanePattern_originKey_destinationKey_key" ON "LanePattern"("originKey", "destinationKey");

-- CreateIndex
CREATE UNIQUE INDEX "BrokerLanePattern_brokerId_lanePatternId_key" ON "BrokerLanePattern"("brokerId", "lanePatternId");

-- CreateIndex
CREATE UNIQUE INDEX "SystemSetting_key_key" ON "SystemSetting"("key");

-- CreateIndex
CREATE INDEX "MarketRateSnapshot_originKey_destinationKey_observedAt_idx" ON "MarketRateSnapshot"("originKey", "destinationKey", "observedAt");

-- AddForeignKey
ALTER TABLE "DriverState" ADD CONSTRAINT "DriverState_driverId_fkey" FOREIGN KEY ("driverId") REFERENCES "Driver"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "DriverState" ADD CONSTRAINT "DriverState_vehicleId_fkey" FOREIGN KEY ("vehicleId") REFERENCES "Vehicle"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "BrokerContact" ADD CONSTRAINT "BrokerContact_brokerId_fkey" FOREIGN KEY ("brokerId") REFERENCES "Broker"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "BrokerInteraction" ADD CONSTRAINT "BrokerInteraction_brokerId_fkey" FOREIGN KEY ("brokerId") REFERENCES "Broker"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Load" ADD CONSTRAINT "Load_brokerId_fkey" FOREIGN KEY ("brokerId") REFERENCES "Broker"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "LoadScore" ADD CONSTRAINT "LoadScore_loadId_fkey" FOREIGN KEY ("loadId") REFERENCES "Load"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "LoadScoreComponent" ADD CONSTRAINT "LoadScoreComponent_loadScoreId_fkey" FOREIGN KEY ("loadScoreId") REFERENCES "LoadScore"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Assignment" ADD CONSTRAINT "Assignment_loadId_fkey" FOREIGN KEY ("loadId") REFERENCES "Load"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Assignment" ADD CONSTRAINT "Assignment_driverId_fkey" FOREIGN KEY ("driverId") REFERENCES "Driver"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Assignment" ADD CONSTRAINT "Assignment_vehicleId_fkey" FOREIGN KEY ("vehicleId") REFERENCES "Vehicle"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Expense" ADD CONSTRAINT "Expense_assignmentId_fkey" FOREIGN KEY ("assignmentId") REFERENCES "Assignment"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Payout" ADD CONSTRAINT "Payout_assignmentId_fkey" FOREIGN KEY ("assignmentId") REFERENCES "Assignment"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "BrokerLanePattern" ADD CONSTRAINT "BrokerLanePattern_brokerId_fkey" FOREIGN KEY ("brokerId") REFERENCES "Broker"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "BrokerLanePattern" ADD CONSTRAINT "BrokerLanePattern_lanePatternId_fkey" FOREIGN KEY ("lanePatternId") REFERENCES "LanePattern"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Document" ADD CONSTRAINT "Document_loadId_fkey" FOREIGN KEY ("loadId") REFERENCES "Load"("id") ON DELETE SET NULL ON UPDATE CASCADE;
