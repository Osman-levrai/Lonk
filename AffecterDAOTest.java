package TEST;
import TEST.MockAffecterDAO;
import objet.affecter;
import org.junit.Test;

import java.sql.SQLException;

import static org.junit.Assert.assertTrue;

public class AffecterDAOTest {

    @Test
    public void testCreateMethod() throws SQLException {
        MockAffecterDAO mockAffecterDAO = new MockAffecterDAO();
        affecter entity = new affecter(); //** Créez un objet affecter pour povoir tester ci la methode renvois true
        mockAffecterDAO.create(entity);
        assertTrue(mockAffecterDAO.isCreateMethodCalled());
    }

    @Test
    public void testUpdateMethod() throws SQLException {
        MockAffecterDAO mockAffecterDAO = new MockAffecterDAO();
        affecter entity = new affecter(); //** Créez un objet affecter pour povoir tester ci la methode renvois true
        mockAffecterDAO.update(entity);
        assertTrue(mockAffecterDAO.isUpdateMethodCalled());
    }

    @Test
    public void testDeleteMethod() throws SQLException {
        MockAffecterDAO mockAffecterDAO = new MockAffecterDAO();
        affecter entity = new affecter(); //** Créez un objet affecter pour povoir tester ci la methode renvois true
        mockAffecterDAO.delete(entity);
        assertTrue(mockAffecterDAO.isDeleteMethodCalled());
    }

    @Test
    public void testRespectContraintesMethod() throws SQLException {
        MockAffecterDAO mockAffecterDAO = new MockAffecterDAO();
        long idPersonnel = 1; //** Mettre un ID  pour povoir tester ci la methode renvois true
        mockAffecterDAO.respectContraintes(idPersonnel);
        assertTrue(mockAffecterDAO.isRespectContraintesMethodCalled());
    }
}
