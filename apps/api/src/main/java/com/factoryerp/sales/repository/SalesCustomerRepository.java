package com.factoryerp.sales.repository;

import com.factoryerp.sales.domain.CustomerCategory;
import com.factoryerp.sales.domain.SalesCustomer;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface SalesCustomerRepository extends JpaRepository<SalesCustomer, UUID> {

    @Query("""
            select customer
            from SalesCustomer customer
            where (:category is null or customer.category = :category)
              and (:active is null or customer.active = :active)
              and (:query is null or lower(customer.name) like lower(concat('%', :query, '%')))
            order by lower(customer.name), customer.name, customer.id
            """)
    List<SalesCustomer> search(
            @Param("category") CustomerCategory category,
            @Param("active") Boolean active,
            @Param("query") String query);

    Optional<SalesCustomer> findById(UUID id);
}
