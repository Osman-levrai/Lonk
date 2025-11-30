package TEST;

import objet.affecter;

import java.sql.SQLException;

import DAO.AffecterDAO;

public class MockAffecterDAO extends AffecterDAO {

    private boolean createMethodCalled = false;
    private boolean updateMethodCalled = false;
    private boolean deleteMethodCalled = false;
    private boolean respectContraintesMethodCalled = false;

    @Override
    public affecter create(affecter entity) throws SQLException {
        
        createMethodCalled = true;
        return entity;
    }

    @Override
    public affecter update(affecter entity) throws SQLException {
        
        updateMethodCalled = true;
        return entity;
    }

    @Override
    public void delete(affecter entity) throws SQLException {
        
        deleteMethodCalled = true;
    }

    public void respectContraintes(long idPersonnel) throws SQLException {
        
        respectContraintesMethodCalled = true;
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

    public boolean isRespectContraintesMethodCalled() {
        return respectContraintesMethodCalled;
    }
}