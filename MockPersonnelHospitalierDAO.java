package TEST;

import objet.PersonnelHospitalier;

import java.sql.SQLException;

import DAO.PersonnelHospitalierDAO;

public class MockPersonnelHospitalierDAO extends PersonnelHospitalierDAO {

    private boolean createMethodCalled = false;
    private boolean updateMethodCalled = false;
    private boolean deleteMethodCalled = false;

    @Override
    public PersonnelHospitalier create(PersonnelHospitalier entity) throws SQLException {
        // Simulation de la méthode create
        createMethodCalled = true;
        return entity;
    }

    @Override
    public PersonnelHospitalier update(PersonnelHospitalier entity) throws SQLException {
        // Simulation de la méthode update
        updateMethodCalled = true;
        return entity;
    }

    @Override
    public void delete(PersonnelHospitalier entity) throws SQLException {
        // Simulation de la méthode delete
        deleteMethodCalled = true;
    }

    // Méthodes pour vérifier si les méthodes ont été appelées
    public boolean isCreateMethodCalled() {
        return createMethodCalled;
    }

    public boolean isUpdateMethodCalled() {
        return updateMethodCalled;
    }

    public boolean isDeleteMethodCalled() {
        return deleteMethodCalled;
    }
}
