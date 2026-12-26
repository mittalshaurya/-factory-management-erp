package com.factoryerp.sync;

public record SyncBatchAck(int received, int newlyApplied) {}
