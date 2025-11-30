package TEST;

import TEST.MockSpecialiteDAO;
import objet.Specialite;
import org.junit.Test;

import java.sql.SQLException;

import static org.junit.Assert.assertTrue;

public class SpecialiteDAOTest {

    @Test
    public void testCreateMethod() throws SQLException {
        MockSpecialiteDAO mockSpecialiteDAO = new MockSpecialiteDAO();
        Specialite entity = new Specialite("test",0); // Créez un objet Specialite fictif pour le test
        mockSpecialiteDAO.create(entity);
        assertTrue(mockSpecialiteDAO.isCreateMethodCalled());
    }

    @Test
    public void testUpdateMethod() throws SQLException {
        MockSpecialiteDAO mockSpecialiteDAO = new MockSpecialiteDAO();
        Specialite entity = new Specialite("test",0); // Créez un objet Specialite fictif pour le test
        mockSpecialiteDAO.update(entity);
        assertTrue(mockSpecialiteDAO.isUpdateMethodCalled());
    }

    @Test
    public void testDeleteMethod() throws SQLException {
        MockSpecialiteDAO mockSpecialiteDAO = new MockSpecialiteDAO();
        Specialite entity = new Specialite("test",0); // Créez un objet Specialite fictif pour le test
        mockSpecialiteDAO.delete(entity);
        assertTrue(mockSpecialiteDAO.isDeleteMethodCalled());
    }
}