import 'package:appariteur/views/widgets/addonglobal/topbar.dart';
import 'package:flutter/material.dart';
import '../../models/pv.dart';
import '../../data/apihelper.dart';
import '../notif/notifScreen.dart';
import 'widgets/pv_card.dart';
import 'widgets/pv_modal.dart';

class PvPage extends StatefulWidget {
  const PvPage({Key? key}) : super(key: key);

  @override
  State<PvPage> createState() => _PvPageState();
}

class _PvPageState extends State<PvPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  PvResponse? _pvResponse;
  
  List<PvItem> _allPvs = [];
  List<PvItem> _filteredPvs = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(_onTabChanged);
    _fetchPVs();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;
    _filterPvs();
  }

  Future<void> _fetchPVs() async {
    setState(() => _isLoading = true);
    final response = await AuthApi.getPVs();
    if (mounted) {
      setState(() {
        _pvResponse = response;
        if (response != null) {
          _allPvs = response.data;
        }
        _isLoading = false;
        _filterPvs();
      });
    }
  }

  void _filterPvs() {
    if (_allPvs.isEmpty) {
      setState(() => _filteredPvs = []);
      return;
    }

    List<PvItem> temp = [];
    int index = _tabController.index;
    
    // 0: Tous, 1: À créer, 2: En cours, 3: Signés
    if (index == 0) {
      temp = _allPvs;
    } else if (index == 1) {
      temp = _allPvs.where((pv) => pv.isSigned != true && pv.pv == null && (pv.myObs == null || pv.myObs!.isEmpty)).toList();
    } else if (index == 2) {
      temp = _allPvs.where((pv) => pv.isSigned != true && (pv.pv != null || (pv.myObs != null && pv.myObs!.isNotEmpty))).toList();
    } else if (index == 3) {
      temp = _allPvs.where((pv) => pv.isSigned == true).toList();
    }

    setState(() {
      _filteredPvs = temp;
    });
  }

  void _openPvModal(PvItem pv) {
    showDialog(
      context: context,
      builder: (ctx) => PvModal(
        pvItem: pv,
        onSaved: () {
          _fetchPVs(); // refresh after save
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar:TopBarS(
        showBackButton: true,
        onNotificationPressed: () {
          Navigator.push(
              context, MaterialPageRoute(builder: (context) => NotifScreen()));
        },
        PageName: "Proces verbaux", // Pass the page name here
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.0),
                  child: Text('Générés automatiquement par salle — signez et ajoutez vos observations', 
                    style: TextStyle(color: Colors.grey, fontSize: 14)),
                ),
                const SizedBox(height: 16),
                
                // Stats
                if (_pvResponse?.stats != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildStatCard(_pvResponse!.stats!.total.toString(), 'SALLES SURVEILLÉES', Colors.black87),
                          const SizedBox(width: 8),
                          _buildStatCard(_pvResponse!.stats!.created.toString(), 'PV CRÉÉS', Colors.blue.shade700),
                          const SizedBox(width: 8),
                          _buildStatCard(_pvResponse!.stats!.signed.toString(), 'PV SIGNÉS', Colors.green.shade600),
                          const SizedBox(width: 8),
                          _buildStatCard(_pvResponse!.stats!.pending.toString(), 'À REMPLIR', Colors.orange.shade700),
                        ],
                      ),
                    ),
                  ),
                
                const SizedBox(height: 16),
                
                // Tabs
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.transparent,
                      ),
                      child: TabBar(
                        controller: _tabController,
                        isScrollable: true,
                        labelColor: Colors.white,
                        unselectedLabelColor: Colors.grey.shade600,
                        indicator: BoxDecoration(
                          color: Colors.red.shade700,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        indicatorSize: TabBarIndicatorSize.tab,
                        indicatorPadding: const EdgeInsets.all(4),
                        tabs: const [
                          Tab(text: 'Tous'),
                          Tab(text: 'À créer'),
                          Tab(text: 'En cours'),
                          Tab(text: 'Signés'),
                        ],
                      ),
                    ),
                  ),
                ),
                
                const SizedBox(height: 8),
                
                // List
                Expanded(
                  child: _filteredPvs.isEmpty
                    ? const Center(child: Text('Aucun PV trouvé'))
                    : ListView.builder(
                        itemCount: _filteredPvs.length,
                        itemBuilder: (context, index) {
                          final pv = _filteredPvs[index];
                          return PvCard(
                            pv: pv,
                            onRemplir: () => _openPvModal(pv),
                          );
                        },
                      ),
                ),
              ],
            ),
    );
  }

  Widget _buildStatCard(String value, String label, Color valueColor) {
    return Container(
      width: 120,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Text(value, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: valueColor)),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.grey), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
