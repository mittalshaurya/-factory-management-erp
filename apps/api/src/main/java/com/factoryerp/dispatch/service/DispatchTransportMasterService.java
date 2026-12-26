package com.factoryerp.dispatch.service;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.common.NotFoundException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@Service
public class DispatchTransportMasterService {
    private final JdbcTemplate jdbc;
    private final AuditService audit;
    public DispatchTransportMasterService(JdbcTemplate jdbc, AuditService audit) { this.jdbc=jdbc; this.audit=audit; }

    @Transactional
    public TransporterView createTransporter(String name,String contactName,String phone,String email,UUID actor) {
        String cleanName=required(name,"Transporter name",160);
        UUID id=UUID.randomUUID(); String code="TRN-"+id.toString().substring(0,8).toUpperCase();
        jdbc.update("INSERT INTO dispatch_transporters(id,transporter_code,legal_name,contact_name,phone,email,created_by,updated_by) VALUES (?,?,?,?,?,?,?,?)",
                id,code,cleanName,clean(contactName,120),clean(phone,40),clean(email,160),actor,actor);
        audit.record(actor,"DISPATCH_TRANSPORTER_CREATED","DISPATCH_TRANSPORTER",id,null,Map.of(),Map.of("code",code,"name",cleanName));
        return transporter(id);
    }
    @Transactional(readOnly=true)
    public List<TransporterView> listTransporters(){return jdbc.query("SELECT id,transporter_code,legal_name,contact_name,phone,email,active FROM dispatch_transporters ORDER BY legal_name,transporter_code",(rs,n)->new TransporterView(rs.getObject("id",UUID.class),rs.getString("transporter_code"),rs.getString("legal_name"),rs.getString("contact_name"),rs.getString("phone"),rs.getString("email"),rs.getBoolean("active")));}
    @Transactional
    public TransporterView updateTransporter(UUID id,String name,String contactName,String phone,String email,UUID actor){
        String cleanName=required(name,"Transporter name",160);
        int changed=jdbc.update("UPDATE dispatch_transporters SET legal_name=?,contact_name=?,phone=?,email=?,updated_by=?,updated_at=CURRENT_TIMESTAMP WHERE id=? AND active=TRUE",
                cleanName,clean(contactName,120),clean(phone,40),clean(email,160),actor,id);
        if(changed==0)throw new NotFoundException("Active transporter was not found.");
        audit.record(actor,"DISPATCH_TRANSPORTER_UPDATED","DISPATCH_TRANSPORTER",id,null,null,Map.of("name",cleanName));
        return transporter(id);
    }

    @Transactional
    public VehicleView createVehicle(String registration,String type,Integer capacity,UUID transporterId,UUID actor){
        String reg=required(registration,"Vehicle registration",40).toUpperCase(java.util.Locale.ROOT);
        String vehicleType=required(type,"Vehicle type",80);
        if(capacity!=null&&capacity<1)throw new IllegalArgumentException("Vehicle box capacity must be positive.");
        if(transporterId!=null)requireActive("dispatch_transporters",transporterId,"Active transporter was not found.");
        UUID id=UUID.randomUUID();
        jdbc.update("INSERT INTO dispatch_vehicles(id,registration_number,vehicle_type,capacity_boxes,transporter_id,created_by,updated_by) VALUES (?,?,?,?,?,?,?)",id,reg,vehicleType,capacity,transporterId,actor,actor);
        audit.record(actor,"DISPATCH_VEHICLE_CREATED","DISPATCH_VEHICLE",id,null,Map.of(),Map.of("registrationNumber",reg,"vehicleType",vehicleType));
        return vehicle(id);
    }
    @Transactional(readOnly=true)
    public List<VehicleView> listVehicles(UUID transporterId){
        String sql = "SELECT id,registration_number,vehicle_type,capacity_boxes,transporter_id,active FROM dispatch_vehicles "
                + (transporterId == null ? "" : "WHERE transporter_id = ? ") + "ORDER BY registration_number";
        return transporterId == null ? jdbc.query(sql,(rs,n)->new VehicleView(rs.getObject("id",UUID.class),rs.getString("registration_number"),rs.getString("vehicle_type"),rs.getObject("capacity_boxes",Integer.class),rs.getObject("transporter_id",UUID.class),rs.getBoolean("active")))
                : jdbc.query(sql,(rs,n)->new VehicleView(rs.getObject("id",UUID.class),rs.getString("registration_number"),rs.getString("vehicle_type"),rs.getObject("capacity_boxes",Integer.class),rs.getObject("transporter_id",UUID.class),rs.getBoolean("active")),transporterId);
    }
    @Transactional
    public VehicleView updateVehicle(UUID id,String registration,String type,Integer capacity,UUID transporterId,UUID actor){
        String reg=required(registration,"Vehicle registration",40).toUpperCase(java.util.Locale.ROOT);
        String vehicleType=required(type,"Vehicle type",80);
        if(capacity!=null&&capacity<1)throw new IllegalArgumentException("Vehicle box capacity must be positive.");
        if(transporterId!=null)requireActive("dispatch_transporters",transporterId,"Active transporter was not found.");
        int changed=jdbc.update("UPDATE dispatch_vehicles SET registration_number=?,vehicle_type=?,capacity_boxes=?,transporter_id=?,updated_by=?,updated_at=CURRENT_TIMESTAMP WHERE id=? AND active=TRUE",
                reg,vehicleType,capacity,transporterId,actor,id);
        if(changed==0)throw new NotFoundException("Active vehicle was not found.");
        audit.record(actor,"DISPATCH_VEHICLE_UPDATED","DISPATCH_VEHICLE",id,null,null,Map.of("registrationNumber",reg,"vehicleType",vehicleType));
        return vehicle(id);
    }

    @Transactional
    public DriverView createDriver(String name,String phone,UUID transporterId,UUID actor){
        String fullName=required(name,"Driver name",160);
        if(transporterId!=null)requireActive("dispatch_transporters",transporterId,"Active transporter was not found.");
        UUID id=UUID.randomUUID();
        jdbc.update("INSERT INTO dispatch_drivers(id,full_name,phone,transporter_id,created_by,updated_by) VALUES (?,?,?,?,?,?)",id,fullName,clean(phone,40),transporterId,actor,actor);
        audit.record(actor,"DISPATCH_DRIVER_CREATED","DISPATCH_DRIVER",id,null,Map.of(),Map.of("name",fullName));
        return driver(id);
    }
    @Transactional
    public DriverView updateDriver(UUID id,String name,String phone,UUID transporterId,UUID actor){
        String fullName=required(name,"Driver name",160);
        if(transporterId!=null)requireActive("dispatch_transporters",transporterId,"Active transporter was not found.");
        int changed=jdbc.update("UPDATE dispatch_drivers SET full_name=?,phone=?,transporter_id=?,updated_by=?,updated_at=CURRENT_TIMESTAMP WHERE id=? AND active=TRUE",
                fullName,clean(phone,40),transporterId,actor,id);
        if(changed==0)throw new NotFoundException("Active driver was not found.");
        audit.record(actor,"DISPATCH_DRIVER_UPDATED","DISPATCH_DRIVER",id,null,null,Map.of("name",fullName));
        return driver(id);
    }

    @Transactional(readOnly=true)
    public List<DriverView> listDrivers(UUID transporterId){
        String sql = "SELECT id,full_name,phone,transporter_id,active FROM dispatch_drivers "
                + (transporterId == null ? "" : "WHERE transporter_id = ? ") + "ORDER BY full_name,id";
        return transporterId == null ? jdbc.query(sql,(rs,n)->new DriverView(rs.getObject("id",UUID.class),rs.getString("full_name"),rs.getString("phone"),rs.getObject("transporter_id",UUID.class),rs.getBoolean("active")))
                : jdbc.query(sql,(rs,n)->new DriverView(rs.getObject("id",UUID.class),rs.getString("full_name"),rs.getString("phone"),rs.getObject("transporter_id",UUID.class),rs.getBoolean("active")),transporterId);
    }

    @Transactional
    public void deactivate(String type,UUID id,UUID actor){
        String table=switch(type){case "transporter"->"dispatch_transporters";case "vehicle"->"dispatch_vehicles";case "driver"->"dispatch_drivers";default->throw new IllegalArgumentException("Unknown transport master type.");};
        int changed=jdbc.update("UPDATE "+table+" SET active=FALSE,updated_by=?,updated_at=CURRENT_TIMESTAMP WHERE id=? AND active=TRUE",actor,id);
        if(changed==0)throw new NotFoundException("Active transport master record was not found.");
        audit.record(actor,"DISPATCH_TRANSPORT_MASTER_DEACTIVATED",table.toUpperCase(java.util.Locale.ROOT),id,"Deactivated; historical shipment snapshots retained",Map.of("active",true),Map.of("active",false));
    }

    @Transactional(readOnly=true)
    public Assignment assignment(UUID transporterId,UUID vehicleId,UUID driverId){
        TransporterView t=transporter(transporterId); VehicleView v=vehicle(vehicleId); DriverView d=driver(driverId);
        if(!t.active()||!v.active()||!d.active())throw new ConflictException("Transporter, vehicle and driver must all be active.");
        if(v.transporterId()!=null&&!v.transporterId().equals(transporterId))throw new ConflictException("Selected vehicle belongs to a different transporter.");
        if(d.transporterId()!=null&&!d.transporterId().equals(transporterId))throw new ConflictException("Selected driver belongs to a different transporter.");
        return new Assignment(t.code(),Map.of("name",t.name(),"contactName",t.contactName()==null?"":t.contactName(),"phone",t.phone()==null?"":t.phone(),"email",t.email()==null?"":t.email()),
                v.registrationNumber(),Map.of("registrationNumber",v.registrationNumber(),"vehicleType",v.vehicleType(),"capacityBoxes",v.capacityBoxes()==null?"":v.capacityBoxes().toString()),
                d.id().toString(),Map.of("name",d.name(),"phone",d.phone()==null?"":d.phone()));
    }

    private TransporterView transporter(UUID id){return jdbc.query("SELECT id,transporter_code,legal_name,contact_name,phone,email,active FROM dispatch_transporters WHERE id=?",(rs,n)->new TransporterView(rs.getObject("id",UUID.class),rs.getString("transporter_code"),rs.getString("legal_name"),rs.getString("contact_name"),rs.getString("phone"),rs.getString("email"),rs.getBoolean("active")),id).stream().findFirst().orElseThrow(()->new NotFoundException("Transporter was not found."));}
    private VehicleView vehicle(UUID id){return jdbc.query("SELECT id,registration_number,vehicle_type,capacity_boxes,transporter_id,active FROM dispatch_vehicles WHERE id=?",(rs,n)->new VehicleView(rs.getObject("id",UUID.class),rs.getString("registration_number"),rs.getString("vehicle_type"),(Integer)rs.getObject("capacity_boxes"),rs.getObject("transporter_id",UUID.class),rs.getBoolean("active")),id).stream().findFirst().orElseThrow(()->new NotFoundException("Vehicle was not found."));}
    private DriverView driver(UUID id){return jdbc.query("SELECT id,full_name,phone,transporter_id,active FROM dispatch_drivers WHERE id=?",(rs,n)->new DriverView(rs.getObject("id",UUID.class),rs.getString("full_name"),rs.getString("phone"),rs.getObject("transporter_id",UUID.class),rs.getBoolean("active")),id).stream().findFirst().orElseThrow(()->new NotFoundException("Driver was not found."));}
    private void requireActive(String table,UUID id,String message){if(jdbc.queryForObject("SELECT COUNT(*) FROM "+table+" WHERE id=? AND active=TRUE",Long.class,id)==0L)throw new NotFoundException(message);}
    private static String required(String value,String label,int max){String v=clean(value,max);if(v==null)throw new IllegalArgumentException(label+" is required.");return v;}
    private static String clean(String value,int max){if(value==null||value.isBlank())return null;String v=value.trim();if(v.length()>max)throw new IllegalArgumentException("Value exceeds "+max+" characters.");return v;}
    public record TransporterView(UUID id,String code,String name,String contactName,String phone,String email,boolean active){}
    public record VehicleView(UUID id,String registrationNumber,String vehicleType,Integer capacityBoxes,UUID transporterId,boolean active){}
    public record DriverView(UUID id,String name,String phone,UUID transporterId,boolean active){}
    public record Assignment(String transporterReference,Map<String,String> transporterSnapshot,String vehicleReference,Map<String,String> vehicleSnapshot,String driverReference,Map<String,String> driverSnapshot){}
}
