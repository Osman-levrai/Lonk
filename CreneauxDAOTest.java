package TEST;

import TEST.MockCreneauxDAO;
import objet.Creneaux;
import org.junit.Test;

import java.sql.SQLException;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;

import static org.junit.Assert.assertTrue;

public class CreneauxDAOTest {

    @Test
    public void testCreateMethod() throws SQLException {
        MockCreneauxDAO mockCreneauxDAO = new MockCreneauxDAO();
        Creneaux entity = new Creneaux(LocalDateTime.of(LocalDate.of(2024, 1, 6), LocalTime.of(20, 22)),  LocalDateTime.of(LocalDate.of(2024, 1, 6), LocalTime.of(22, 22))); //** Créez un objet affecter pour povoir tester ci la methode renvois true
        mockCreneauxDAO.create(entity);
        assertTrue(mockCreneauxDAO.isCreateMethodCalled());
    }

    @Test
    public void testUpdateMethod() throws SQLException {
        MockCreneauxDAO mockCreneauxDAO = new MockCreneauxDAO();
        Creneaux entity = new Creneaux(LocalDateTime.of(LocalDate.of(2024, 1, 6), LocalTime.of(20, 22)),  LocalDateTime.of(LocalDate.of(2024, 1, 6), LocalTime.of(22, 22))); //** Créez un objet affecter pour povoir tester ci la methode renvois true
        mockCreneauxDAO.update(entity);
        assertTrue(mockCreneauxDAO.isUpdateMethodCalled());
    }

    @Test
    public void testDeleteMethod() throws SQLException {
        MockCreneauxDAO mockCreneauxDAO = new MockCreneauxDAO();
        Creneaux entity = new Creneaux(LocalDateTime.of(LocalDate.of(2024, 1, 6), LocalTime.of(20, 22)),  LocalDateTime.of(LocalDate.of(2024, 1, 6), LocalTime.of(22, 22))); ; //** Créez un objet affecter pour povoir tester ci la methode renvois true
        mockCreneauxDAO.delete(entity);
        assertTrue(mockCreneauxDAO.isDeleteMethodCalled());
    }
}
