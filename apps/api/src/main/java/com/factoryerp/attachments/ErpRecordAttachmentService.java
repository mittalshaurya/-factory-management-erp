package com.factoryerp.attachments;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.maintenance.attachment.AttachmentContentTypeDetector;
import com.factoryerp.maintenance.attachment.AttachmentEncryptionService;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.web.multipart.MultipartFile;
import java.io.IOException;
import java.nio.file.*;
import java.nio.file.attribute.PosixFilePermission;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.Instant;
import java.util.*;
import java.util.HexFormat;

@Service
public class ErpRecordAttachmentService {
    private static final Map<String,String> TABLES = Map.ofEntries(
        Map.entry("PURCHASES:PURCHASE_ORDER","purchase_orders"), Map.entry("PURCHASES:PURCHASE_ORDER_LINE","purchase_order_lines"),
        Map.entry("PURCHASES:GOODS_RECEIPT","goods_receipts"), Map.entry("PURCHASES:GOODS_RECEIPT_LINE","goods_receipt_lines"), Map.entry("PURCHASES:SUPPLIER","suppliers"),
        Map.entry("QUALITY:QUALITY_REPORT","quality_reports"), Map.entry("QUALITY:QUALITY_OBSERVATION","quality_observations"),
        Map.entry("QUALITY:GLUE_INSPECTION_REPORT","glue_inspection_reports"), Map.entry("QUALITY:PDI_REPORT","quality_pdi_reports"),
        Map.entry("QUALITY:INWARD_INSPECTION","quality_inward_inspections"), Map.entry("QUALITY:FINISHED_BOX_INSPECTION","quality_finished_box_inspections"), Map.entry("QUALITY:INCOMING_KRAFT_PAPER_REPORT","incoming_kraft_paper_reports"), Map.entry("QUALITY:INCOMING_KRAFT_PAPER_REEL","incoming_kraft_paper_reels"),
        Map.entry("QUALITY:SPECIAL_ATTENTION_CASE","quality_special_attention_cases"), Map.entry("QUALITY:SECONDARY_INSPECTION","quality_secondary_inspections"), Map.entry("QUALITY:ADMIN_REVIEW","quality_admin_reviews"),
        Map.entry("WAREHOUSE:INWARD","warehouse_inwards"), Map.entry("WAREHOUSE:STOCKTAKE","warehouse_stocktakes"), Map.entry("WAREHOUSE:REEL","warehouse_stock_reels"),
        Map.entry("MAINTENANCE:BREAKDOWN","maintenance_breakdowns"), Map.entry("MAINTENANCE:MACHINE","master_machines"),
        Map.entry("DISPATCH:SHIPMENT","dispatch_shipments"), Map.entry("DISPATCH:TRANSPORTER","dispatch_transporters"), Map.entry("DISPATCH:VEHICLE","dispatch_vehicles"),
        Map.entry("PRODUCTION:JOB_CARD","production_job_cards"), Map.entry("PRODUCTION:STAGE_RECORD","production_stage_records"), Map.entry("PRODUCTION:REWORK_RECORD","production_rework_records"), Map.entry("PRODUCTION:BUNDLE","production_bundles"),
        Map.entry("SALES:SALES_ORDER","sales_orders"), Map.entry("SALES:DISPATCH_REQUEST","sales_dispatch_requests"), Map.entry("SALES:CUSTOMER_RETURN","sales_customer_returns")
    );
    private final JdbcTemplate jdbc; private final AuditService audit; private final AttachmentEncryptionService encryption;
    private final AttachmentContentTypeDetector detector; private final Path root; private final String activeKeyVersion; private final long maxBytes;

    public ErpRecordAttachmentService(JdbcTemplate jdbc,AuditService audit,AttachmentEncryptionService encryption,
            AttachmentContentTypeDetector detector,@Value("${erp.attachments.storage-directory:}") String directory,
            @Value("${erp.attachments.active-key-version:v1}") String activeKeyVersion,
            @Value("${erp.attachments.max-bytes:15728640}") long maxBytes) {
        this.jdbc=jdbc;this.audit=audit;this.encryption=encryption;this.detector=detector;
        this.root=directory==null||directory.isBlank()?null:Path.of(directory).toAbsolutePath().normalize();
        this.activeKeyVersion=activeKeyVersion==null?"":activeKeyVersion.trim();this.maxBytes=maxBytes;
    }

    @Transactional
    public AttachmentView upload(String module,String recordType,UUID recordId,MultipartFile file,UUID actor) {
        String owner=normaliseModule(module),type=normaliseType(recordType);requireRecord(owner,type,recordId);
        if(actor==null)throw new IllegalArgumentException("Authenticated uploader is required.");
        if(file==null||file.isEmpty())throw new IllegalArgumentException("Attachment file is required.");
        if(root==null||activeKeyVersion.isBlank())throw new IllegalStateException("Shared attachment storage and active key version must be configured.");
        if(maxBytes<1||file.getSize()>maxBytes)throw new IllegalArgumentException("Attachment exceeds the configured size limit.");
        byte[] plain;
        try{plain=file.getBytes();}catch(IOException ex){throw new IllegalArgumentException("Attachment file could not be read.",ex);}
        try {
            if(plain.length==0||plain.length>maxBytes)throw new IllegalArgumentException("Attachment is empty or exceeds the configured size limit.");
            String media=detector.detect(plain),filename=safeFilename(file.getOriginalFilename());
            UUID id=UUID.randomUUID(),objectKey=UUID.randomUUID();Path path=objectPath(objectKey.toString());
            AttachmentEncryptionService.EncryptedAttachment envelope=encryption.encrypt(recordId,objectKey.toString(),activeKeyVersion,plain);
            byte[] cipher=envelope.payload();
            try{
                writeObject(path,cipher);registerRollbackCleanup(path);
                String checksum=HexFormat.of().formatHex(sha256(plain));
                jdbc.update("""
                    INSERT INTO erp_record_attachments
                    (id,module_code,record_type,record_id,storage_object_key,original_filename,detected_media_type,
                     size_bytes,sha256_checksum,encryption_key_version,uploaded_by)
                    VALUES (?,?,?,?,?,?,?,?,?,?,?)
                    """,id,owner,type,recordId,objectKey,filename,media,plain.length,checksum,activeKeyVersion,actor);
                audit.record(actor,"ERP_RECORD_ATTACHMENT_UPLOADED","ERP_RECORD_ATTACHMENT",id,"Encrypted attachment uploaded",null,
                        Map.of("module",owner,"recordType",type,"recordId",recordId.toString(),"mediaType",media,"sizeBytes",plain.length,"sha256",checksum));
                return view(find(id));
            }catch(RuntimeException ex){deleteQuietly(path);throw ex;}
            finally{Arrays.fill(cipher,(byte)0);envelope.destroy();}
        } finally { Arrays.fill(plain,(byte)0); }
    }

    @Transactional(readOnly=true)
    public List<AttachmentView> list(String module,String recordType,UUID recordId){
        String owner=normaliseModule(module),type=normaliseType(recordType);requireRecord(owner,type,recordId);
        return jdbc.query("SELECT * FROM erp_record_attachments WHERE module_code=? AND record_type=? AND record_id=? ORDER BY uploaded_at DESC,id DESC",
                (rs,row)->view(map(rs)),owner,type,recordId);
    }
    @Transactional(readOnly=true) public String moduleForAttachment(UUID id){return find(id).moduleCode();}
    @Transactional(readOnly=true) public String recordTypeForAttachment(UUID id){return find(id).recordType();}

    @Transactional(readOnly=true)
    public DownloadedAttachment download(UUID id){
        AttachmentMetadata m=find(id);byte[] cipher=readObject(objectPath(m.storageObjectKey()));
        AttachmentEncryptionService.EncryptedAttachment envelope=new AttachmentEncryptionService.EncryptedAttachment(m.encryptionKeyVersion(),cipher);
        try{
            byte[] plain=encryption.decrypt(m.recordId(),m.storageObjectKey(),envelope);
            try {
                if(plain.length!=m.sizeBytes()||!MessageDigest.isEqual(HexFormat.of().parseHex(m.sha256Checksum()),sha256(plain))
                        ||!m.detectedMediaType().equals(detector.detect(plain)))
                    throw new IllegalStateException("Attachment integrity check failed.");
                return new DownloadedAttachment(view(m),plain);
            } catch(RuntimeException ex) { Arrays.fill(plain,(byte)0); throw ex; }
        }finally{Arrays.fill(cipher,(byte)0);envelope.destroy();}
    }

    @Transactional
    public AttachmentView archive(UUID id,UUID actor){
        AttachmentMetadata m=findForUpdate(id);if(m.archivedAt()!=null)return view(m);
        jdbc.update("UPDATE erp_record_attachments SET archived_at=CURRENT_TIMESTAMP,archived_by=? WHERE id=?",actor,id);
        audit.record(actor,"ERP_RECORD_ATTACHMENT_ARCHIVED","ERP_RECORD_ATTACHMENT",id,"Attachment archived; encrypted object retained",null,
                Map.of("module",m.moduleCode(),"recordId",m.recordId().toString()));
        return view(find(id));
    }

    @Transactional
    public AttachmentView rotateKey(UUID id,String targetVersion,UUID actor){
        if(targetVersion==null||targetVersion.isBlank()||targetVersion.length()>40)throw new IllegalArgumentException("Valid target key version is required.");
        AttachmentMetadata m=findForUpdate(id);if(targetVersion.equals(m.encryptionKeyVersion()))throw new IllegalArgumentException("Attachment already uses the requested key version.");
        byte[] cipher=readObject(objectPath(m.storageObjectKey()));
        AttachmentEncryptionService.EncryptedAttachment oldEnvelope=new AttachmentEncryptionService.EncryptedAttachment(m.encryptionKeyVersion(),cipher);
        byte[] plain;
        try{plain=encryption.decrypt(m.recordId(),m.storageObjectKey(),oldEnvelope);}finally{Arrays.fill(cipher,(byte)0);oldEnvelope.destroy();}
        try{
            if(plain.length!=m.sizeBytes()||!MessageDigest.isEqual(HexFormat.of().parseHex(m.sha256Checksum()),sha256(plain)))throw new IllegalStateException("Attachment integrity check failed before key rotation.");
            UUID newKey=UUID.randomUUID();Path newPath=objectPath(newKey.toString());
            AttachmentEncryptionService.EncryptedAttachment next=encryption.encrypt(m.recordId(),newKey.toString(),targetVersion,plain);
            byte[] nextCipher=next.payload();
            try{writeObject(newPath,nextCipher);registerRollbackCleanup(newPath);}finally{Arrays.fill(nextCipher,(byte)0);next.destroy();}
            jdbc.update("UPDATE erp_record_attachments SET storage_object_key=?,encryption_key_version=? WHERE id=?",newKey,targetVersion,id);
            audit.record(actor,"ERP_RECORD_ATTACHMENT_KEY_ROTATED","ERP_RECORD_ATTACHMENT",id,"Attachment re-encrypted; prior encrypted object retained",
                    Map.of("storageObjectKey",m.storageObjectKey(),"keyVersion",m.encryptionKeyVersion()),
                    Map.of("storageObjectKey",newKey.toString(),"keyVersion",targetVersion,"previousObjectRetained",true));
            return view(find(id));
        }finally{Arrays.fill(plain,(byte)0);}
    }

    private void requireRecord(String module,String type,UUID id){
        if(id==null)throw new IllegalArgumentException("Attachment owner record ID is required.");
        String table=TABLES.get(module+":"+type);if(table==null)throw new IllegalArgumentException("Unsupported attachment owner record type for module "+module+".");
        if(jdbc.queryForObject("SELECT COUNT(*) FROM "+table+" WHERE id=?",Long.class,id)==0L)throw new NotFoundException("Attachment owner record was not found.");
    }
    private AttachmentMetadata find(UUID id){return jdbc.query("SELECT * FROM erp_record_attachments WHERE id=?",(rs,row)->map(rs),id).stream().findFirst().orElseThrow(()->new NotFoundException("Attachment was not found."));}
    private AttachmentMetadata findForUpdate(UUID id){return jdbc.query("SELECT * FROM erp_record_attachments WHERE id=? FOR UPDATE",(rs,row)->map(rs),id).stream().findFirst().orElseThrow(()->new NotFoundException("Attachment was not found."));}
    private static AttachmentMetadata map(java.sql.ResultSet rs)throws java.sql.SQLException{
        java.sql.Timestamp archived=rs.getTimestamp("archived_at");
        return new AttachmentMetadata(rs.getObject("id",UUID.class),rs.getString("module_code"),rs.getString("record_type"),rs.getObject("record_id",UUID.class),
                rs.getString("storage_object_key"),rs.getString("original_filename"),rs.getString("detected_media_type"),rs.getLong("size_bytes"),
                rs.getString("sha256_checksum"),rs.getString("encryption_key_version"),rs.getObject("uploaded_by",UUID.class),
                rs.getTimestamp("uploaded_at").toInstant(),archived==null?null:archived.toInstant(),rs.getObject("archived_by",UUID.class));
    }
    private static AttachmentView view(AttachmentMetadata m){return new AttachmentView(m.id(),m.moduleCode(),m.recordType(),m.recordId(),m.originalFilename(),m.detectedMediaType(),m.sizeBytes(),m.sha256Checksum(),m.encryptionKeyVersion(),m.uploadedBy(),m.uploadedAt(),m.archivedAt(),m.archivedBy());}
    private static String normaliseModule(String v){try{return Module.valueOf(v.trim().toUpperCase(Locale.ROOT)).name();}catch(Exception ex){throw new IllegalArgumentException("Unsupported attachment module.");}}
    private static String normaliseType(String v){if(v==null||!v.matches("[A-Za-z0-9_]{1,64}"))throw new IllegalArgumentException("Invalid attachment record type.");return v.toUpperCase(Locale.ROOT);}
    private Path objectPath(String key){if(root==null)throw new IllegalStateException("Attachment storage directory is not configured.");UUID id=UUID.fromString(key);Path p=root.resolve(id+".enc").normalize();if(!p.startsWith(root))throw new IllegalArgumentException("Invalid attachment storage key.");return p;}
    private void writeObject(Path path,byte[] bytes){
        try{
            Files.createDirectories(root);
            if(Files.isSymbolicLink(root)||!Files.isDirectory(root,LinkOption.NOFOLLOW_LINKS))throw new IllegalStateException("Attachment storage directory is unsafe.");
            try{Files.setPosixFilePermissions(root,Set.of(PosixFilePermission.OWNER_READ,PosixFilePermission.OWNER_WRITE,PosixFilePermission.OWNER_EXECUTE));}catch(UnsupportedOperationException ignored){}
            if(Files.exists(path,LinkOption.NOFOLLOW_LINKS))throw new IllegalStateException("Attachment object already exists.");
            Files.write(path,bytes,StandardOpenOption.CREATE_NEW,StandardOpenOption.WRITE);
            try{Files.setPosixFilePermissions(path,Set.of(PosixFilePermission.OWNER_READ,PosixFilePermission.OWNER_WRITE));}catch(UnsupportedOperationException ignored){}
            verifyOwnerOnlyDirectory(root);verifyOwnerOnlyFile(path);
        }catch(IOException ex){throw new IllegalStateException("Encrypted attachment could not be stored.",ex);}
    }
    private byte[] readObject(Path path){
        try{if(root==null||Files.isSymbolicLink(root)||!Files.isDirectory(root,LinkOption.NOFOLLOW_LINKS)
                ||Files.isSymbolicLink(path)||!Files.isRegularFile(path,LinkOption.NOFOLLOW_LINKS)
                ||Files.size(path)<=28||Files.size(path)>maxBytes+28)throw new NotFoundException("Encrypted attachment object is unavailable.");
            verifyOwnerOnlyDirectory(root);verifyOwnerOnlyFile(path);return Files.readAllBytes(path);}
        catch(IOException ex){throw new NotFoundException("Encrypted attachment object is unavailable.");}
    }
    private void registerRollbackCleanup(Path path){if(!TransactionSynchronizationManager.isSynchronizationActive())return;TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization(){@Override public void afterCompletion(int status){if(status!=STATUS_COMMITTED)deleteQuietly(path);}});}
    private static void deleteQuietly(Path p){try{Files.deleteIfExists(p);}catch(IOException ignored){}}
    private static byte[] sha256(byte[] b){try{return MessageDigest.getInstance("SHA-256").digest(b);}catch(NoSuchAlgorithmException ex){throw new IllegalStateException("SHA-256 unavailable.",ex);}}
    private static String safeFilename(String name){String v=name==null?"attachment":name.replace('\\','/');int slash=v.lastIndexOf('/');if(slash>=0)v=v.substring(slash+1);v=v.replaceAll("[\\p{Cntrl}]","_").trim();if(v.isBlank())v="attachment";return v.length()>255?v.substring(v.length()-255):v;}
    private static void verifyOwnerOnlyDirectory(Path p)throws IOException{try{Set<PosixFilePermission>s=Files.getPosixFilePermissions(p,LinkOption.NOFOLLOW_LINKS);if(!s.contains(PosixFilePermission.OWNER_READ)||!s.contains(PosixFilePermission.OWNER_WRITE)||!s.contains(PosixFilePermission.OWNER_EXECUTE)||s.stream().anyMatch(x->x.name().startsWith("GROUP_")||x.name().startsWith("OTHERS_")))throw new IllegalStateException("Attachment directory permissions are unsafe.");}catch(UnsupportedOperationException ignored){}}
    private static void verifyOwnerOnlyFile(Path p)throws IOException{try{Set<PosixFilePermission>s=Files.getPosixFilePermissions(p,LinkOption.NOFOLLOW_LINKS);if(!s.contains(PosixFilePermission.OWNER_READ)||!s.contains(PosixFilePermission.OWNER_WRITE)||s.stream().anyMatch(x->x.name().startsWith("GROUP_")||x.name().startsWith("OTHERS_")))throw new IllegalStateException("Attachment file permissions are unsafe.");}catch(UnsupportedOperationException ignored){}}
    public enum Module{PURCHASES,QUALITY,WAREHOUSE,MAINTENANCE,DISPATCH,SALES,PRODUCTION}
    private record AttachmentMetadata(UUID id,String moduleCode,String recordType,UUID recordId,String storageObjectKey,String originalFilename,String detectedMediaType,long sizeBytes,String sha256Checksum,String encryptionKeyVersion,UUID uploadedBy,Instant uploadedAt,Instant archivedAt,UUID archivedBy){}
    public record AttachmentView(UUID id,String module,String recordType,UUID recordId,String originalFilename,String detectedMediaType,long sizeBytes,String sha256Checksum,String encryptionKeyVersion,UUID uploadedBy,Instant uploadedAt,Instant archivedAt,UUID archivedBy){}
    public record DownloadedAttachment(AttachmentView metadata,byte[] content){}
}
