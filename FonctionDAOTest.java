package TEST;

import TEST.MockFonctionDAO;
import objet.Fonction;
import org.junit.Test;

import java.sql.SQLException;

import static org.junit.Assert.assertTrue;

public class FonctionDAOTest {

    @Test
    public void testCreateMethod() throws SQLException {
        MockFonctionDAO mockFonctionDAO = new MockFonctionDAO();
        Fonction entity = new Fonction(null); // Créez un objet Fonction fictif pour le test
        mockFonctionDAO.create(entity);
        assertTrue(mockFonctionDAO.isCreateMethodCalled());
    }

    @Test
    public void testUpdateMethod() throws SQLException {
        MockFonctionDAO mockFonctionDAO = new MockFonctionDAO();
        Fonction entity = new Fonction(null); // Créez un objet Fonction fictif pour le test
        mockFonctionDAO.update(entity);
        assertTrue(mockFonctionDAO.isUpdateMethodCalled());
    }

    @Test
    public void testDeleteMethod() throws SQLException {
        MockFonctionDAO mockFonctionDAO = new MockFonctionDAO();
        Fonction entity = new Fonction(null); // Créez un objet Fonction fictif pour le test
        mockFonctionDAO.delete(entity);
        assertTrue(mockFonctionDAO.isDeleteMethodCalled());
    }
}
