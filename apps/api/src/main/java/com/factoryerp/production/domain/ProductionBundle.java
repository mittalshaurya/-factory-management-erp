package com.factoryerp.production.domain;
import jakarta.persistence.*;
import java.time.Instant;
import java.util.UUID;
@Entity @Table(name="production_bundles")
public class ProductionBundle {
 @Id @GeneratedValue(strategy=GenerationType.UUID) private UUID id;
 @Column(name="job_card_id",nullable=false) private UUID jobCardId;
 @Column(name="bundle_count",nullable=false) private int bundleCount;
 @Column(name="boxes_per_bundle",nullable=false) private int boxesPerBundle=25;
 @Column(name="total_boxes",nullable=false) private int totalBoxes;
 @Column(name="recorded_by",nullable=false) private UUID recordedBy;
 @Column(name="bundled_at",nullable=false,updatable=false) private Instant bundledAt=Instant.now();
 protected ProductionBundle(){}
 public ProductionBundle(UUID job,int bundles,UUID actor){if(job==null||actor==null||bundles<=0||bundles>Integer.MAX_VALUE/25)throw new IllegalArgumentException("Job, actor and supported positive bundle count are required");jobCardId=job;bundleCount=bundles;totalBoxes=Math.multiplyExact(bundles,25);recordedBy=actor;}
 public UUID getId(){return id;} public UUID getJobCardId(){return jobCardId;} public int getBundleCount(){return bundleCount;} public int getTotalBoxes(){return totalBoxes;} public Instant getBundledAt(){return bundledAt;}
}
