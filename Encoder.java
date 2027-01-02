package com.shsm.api.tools;

import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;

public class Encoder {
    public static void main(String[] args) {
        String hash = new BCryptPasswordEncoder(12).encode("Admin123!");
        System.out.println(hash);
    }
}


/**

* Generar hash de contraseña para el usuario admin
 
    mvn -q dependency:build-classpath -Dmdep.outputFile=/tmp/shsm-classpath
    java -cp "$(cat /tmp/shsm-classpath)" enconder.java

* Generar usuario admin en la base de datos con el hash generado

    CALL sp_crear_usuario_admin('admin_alberto', '$2a$12$C7ixJIKZc15RA2ScpPhdhOodbbqK4RlLc7F/uEKhvxumnk3vT6TKy');
 
* Generar hash de contraseña para el usuario agente
    CALL sp_crear_usuario_agente('nombre_usuario', 'HASH_BCRYPT');
    
*/