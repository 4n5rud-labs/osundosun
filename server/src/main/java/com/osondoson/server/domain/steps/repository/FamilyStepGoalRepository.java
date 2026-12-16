package com.osondoson.server.domain.steps.repository;

import com.osondoson.server.domain.steps.entity.FamilyStepGoal;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

/** 가족마다 한 줄, PK는 familyId. */
public interface FamilyStepGoalRepository extends JpaRepository<FamilyStepGoal, UUID> {
}
