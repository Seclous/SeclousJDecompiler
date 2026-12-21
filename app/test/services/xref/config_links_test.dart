import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/services/xref/config_links.dart';

void main() {
  test('isConfigFile: services files and XML files', () {
    expect(ConfigLinks.isConfigFile('META-INF/services/com.acme.Api'), isTrue);
    expect(ConfigLinks.isConfigFile('WEB-INF/classes/META-INF/services/com.acme.Api'), isTrue);
    expect(ConfigLinks.isConfigFile('WEB-INF/web.XML'), isTrue);
    expect(ConfigLinks.isConfigFile('META-INF/services/sub/x'), isFalse);
    expect(ConfigLinks.isConfigFile('app.properties'), isFalse);
  });

  test('META-INF/services: the service to each listed implementation, comments and blanks skipped', () {
    final links = ConfigLinks.read(
      'BOOT-INF/classes/META-INF/services/com.acme.Api',
      '# providers\r\ncom.acme.impl.First\n\n  com.acme.impl.Second  # trailing comment\nnot a class\ncom.acme.Api\n',
    );
    expect(links, const [
      ConfigLinkIn(line: 2, from: 'com/acme/Api', to: 'com/acme/impl/First'),
      ConfigLinkIn(line: 4, from: 'com/acme/Api', to: 'com/acme/impl/Second'),
    ]);
    expect(ConfigLinks.read('META-INF/services/not a name', 'com.acme.X'), isEmpty);
  });

  test('ejb-jar.xml: each interface to the bean class', () {
    const xml = '''
<ejb-jar>
  <enterprise-beans>
    <session>
      <ejb-name>Orders</ejb-name>
      <home>com.acme.OrdersHome</home>
      <remote>com.acme.Orders</remote>
      <!-- <local>com.acme.Commented</local> -->
      <business-local>com.acme.OrdersLocal</business-local>
      <ejb-class>com.acme.OrdersBean</ejb-class>
    </session>
    <entity><home>com.acme.NoClass</home></entity>
  </enterprise-beans>
</ejb-jar>''';
    expect(ConfigLinks.read('META-INF/ejb-jar.xml', xml), const [
      ConfigLinkIn(line: 5, from: 'com/acme/OrdersHome', to: 'com/acme/OrdersBean'),
      ConfigLinkIn(line: 6, from: 'com/acme/Orders', to: 'com/acme/OrdersBean'),
      ConfigLinkIn(line: 8, from: 'com/acme/OrdersLocal', to: 'com/acme/OrdersBean'),
    ]);
  });

  test('Spring XML: references, inner beans, aliases, p: / c: namespaces', () {
    const xml = '''
<beans xmlns="http://www.springframework.org/schema/beans" xmlns:p="http://www.springframework.org/schema/p">
  <bean id="service" class="com.acme.Service">
    <property name="repo" ref="repository"/>
    <constructor-arg><ref bean="cache"/></constructor-arg>
    <property name="helper">
      <bean class="com.acme.Helper"/>
    </property>
    <!-- <property name="x" ref="ghost"/> -->
  </bean>
  <bean name="repository, repo2" class="com.acme.Repository" p:dataSource-ref="ds"/>
  <bean id="ds" class="com.acme.DataSource"/>
  <alias name="realCache" alias="cache"/>
  <bean id="realCache" class='com.acme.Cache'/>
  <bean id="unknownRef" class="com.acme.Lonely"><property name="x" ref="missing"/></bean>
</beans>''';
    expect(ConfigLinks.read('WEB-INF/applicationContext.xml', xml).toSet(), {
      const ConfigLinkIn(line: 3, from: 'com/acme/Service', to: 'com/acme/Repository'),
      const ConfigLinkIn(line: 4, from: 'com/acme/Service', to: 'com/acme/Cache'),
      const ConfigLinkIn(line: 6, from: 'com/acme/Service', to: 'com/acme/Helper'),
      const ConfigLinkIn(line: 10, from: 'com/acme/Repository', to: 'com/acme/DataSource'),
    });
  });

  test('other XML and non-config files give nothing', () {
    expect(
      ConfigLinks.read('WEB-INF/web.xml', '<web-app><servlet-class>com.acme.S</servlet-class></web-app>'),
      isEmpty,
    );
    expect(ConfigLinks.read('pom.xml', '<beans>no namespace</beans>'), isEmpty);
    expect(ConfigLinks.read('a.properties', 'x=com.acme.Foo'), isEmpty);
  });
}
