"
I test `LmNetworkSimplexLayerer`: its layers have the smallest total weighted edge length, compared with an exhaustive search on small random graphs, keep the minimum lengths, and put nodes that can move freely on the least crowded layer.
"
Class {
	#name : 'LmNetworkSimplexLayererTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'helpers' }
LmNetworkSimplexLayererTest >> acyclicLengthOf: aGraph with: aLayerer [
	"Answer the total weighted length of the connections of the top level of aGraph once its cycles are broken, laid out by aLayerer."

	| level mapping acyclic layers |
	level := LmLevel childrenOf: aGraph.
	mapping := LmDepthFirstCycleRemover new acyclicConnectionsOf: level.
	acyclic := (level connections collect: [ :each | mapping at: each ] as: OrderedCollection) removeDuplicates.
	layers := aLayerer layersOf: level connections: acyclic.
	^ acyclic
		  inject: 0
		  into: [ :sum :each |
		  sum + ((level weightBetween: each key and: each value) * ((layers at: each value) - (layers at: each key))) ]
]

{ #category : 'helpers' }
LmNetworkSimplexLayererTest >> graphOf: aCollectionOfModels edges: anArrayOfTriples [
	"Answer a graph of nodes for aCollectionOfModels with an edge per triple (source model, target model, weight)."

	| graph |
	graph := LmGraph new.
	aCollectionOfModels do: [ :each | graph addNode: each extent: 10 @ 10 ].
	anArrayOfTriples do: [ :each | (graph addEdgeFromModel: each first toModel: each second) weight: each third ].
	^ graph
]

{ #category : 'helpers' }
LmNetworkSimplexLayererTest >> layersOf: aGraph [
	"Answer the layer of the model of each node of aGraph, assumed acyclic."

	^ self layersOf: aGraph with: LmNetworkSimplexLayerer new
]

{ #category : 'helpers' }
LmNetworkSimplexLayererTest >> layersOf: aGraph with: aLayerer [

	| level layers |
	level := LmLevel childrenOf: aGraph.
	layers := aLayerer layersOf: level connections: level connections.
	^ aGraph nodes inject: Dictionary new into: [ :result :each |
		  result
			  at: each model put: (layers at: each);
			  yourself ]
]

{ #category : 'helpers' }
LmNetworkSimplexLayererTest >> lengthOf: aGraph in: aDictionary [
	"Answer the total weighted length of the edges of aGraph for the layers of the models in aDictionary."

	^ aGraph edges
		  inject: 0
		  into: [ :sum :each | sum + (each weight * ((aDictionary at: each target model) - (aDictionary at: each source model))) ]
]

{ #category : 'helpers' }
LmNetworkSimplexLayererTest >> randomGraphFrom: aRandom [
	"Answer an acyclic graph of six nodes 1 to 6, each pair i < j joined with probability 0.5 by an edge from i to j of weight 1 to 3."

	| triples |
	triples := OrderedCollection new.
	1 to: 6 do: [ :i |
		i + 1 to: 6 do: [ :j |
			aRandom next < 0.5 ifTrue: [
				triples add: {
					i.
					j.
					(aRandom nextInteger: 3) } ] ] ].
	^ self graphOf: (1 to: 6) edges: triples
]

{ #category : 'helpers' }
LmNetworkSimplexLayererTest >> smallestLengthOf: aGraph [
	"Answer the smallest total weighted length of the edges of aGraph over all its layerings, found by trying every layer from 1 to the number of nodes for each node, in the order of the models (assumed topological, edges going from a smaller to a larger model)."

	| models best layers search |
	models := aGraph nodes collect: [ :each | each model ] as: Array.
	best := Float infinity.
	layers := Dictionary new.
	search := nil.
	search := [ :index |
		          index > models size
			          ifTrue: [ best := best min: (self lengthOf: aGraph in: layers) ]
			          ifFalse: [
				          | lowest |
				          lowest := (aGraph edges select: [ :each | each target model = (models at: index) ])
					                    inject: 1
					                    into: [ :max :each | max max: (layers at: each source model) + each minimumLength ].
				          lowest to: models size do: [ :layer |
					          layers at: (models at: index) put: layer.
					          search value: index + 1 ].
				          layers removeKey: (models at: index) ifAbsent: [ ] ] ].
	search value: 1.
	^ best
]

{ #category : 'tests' }
LmNetworkSimplexLayererTest >> testEachComponentStartsAtLayerOne [

	| layers |
	layers := self layersOf: (self graphOf: #( #a #b #c #d #e ) edges: #( #( #a #b 1 ) #( #c #d 1 ) #( #d #e 1 ) )).
	self assert: (#( #a #b #c #d #e ) collect: [ :each | layers at: each ]) equals: #( 1 2 1 2 3 )
]

{ #category : 'tests' }
LmNetworkSimplexLayererTest >> testHeavierEdgeIsShortened [
	"x hangs between a (layer 1) and d (layer 4): it sits next to the end of its heavier edge."

	| chain |
	chain := #( #( #a #b 1 ) #( #b #c 1 ) #( #c #d 1 ) ).
	self
		assert: ((self layersOf: (self graphOf: #( #a #b #c #d #x ) edges: chain , #( #( #a #x 3 ) #( #x #d 1 ) ))) at: #x)
		equals: 2.
	self
		assert: ((self layersOf: (self graphOf: #( #a #b #c #d #x ) edges: chain , #( #( #a #x 1 ) #( #x #d 3 ) ))) at: #x)
		equals: 3
]

{ #category : 'tests' }
LmNetworkSimplexLayererTest >> testLargeSampleHasShorterEdgesThanWithShortEdgesLayerer [

	| graph |
	graph := LmSugiyamaLayout sampleLargeGraph graph.
	self assert:
		(self acyclicLengthOf: graph with: LmNetworkSimplexLayerer new) < (self acyclicLengthOf: graph with: LmShortEdgesLayerer new)
]

{ #category : 'tests' }
LmNetworkSimplexLayererTest >> testMinimumLengthsAreKept [

	| graph layers |
	graph := self graphOf: #( #a #b #c ) edges: #( #( #a #b 1 ) #( #b #c 1 ) ).
	graph edges first minimumLength: 3.
	layers := self layersOf: graph.
	self assert: (#( #a #b #c ) collect: [ :each | layers at: each ]) equals: #( 1 4 5 )
]

{ #category : 'tests' }
LmNetworkSimplexLayererTest >> testNodeThatCanMoveFreelyGoesToTheLeastCrowdedLayer [
	"x has one edge in and one out of the same weight: layers 2 and 3 give the same length, and layer 3 has fewer nodes."

	| layers |
	layers := self layersOf: (self
		           graphOf: #( #a #b1 #b2 #c #d #x )
		           edges: #( #( #a #b1 1 ) #( #a #b2 1 ) #( #b1 #c 1 ) #( #b2 #c 1 ) #( #c #d 1 ) #( #a #x 1 ) #( #x #d 1 ) )).
	self assert: (layers at: #x) equals: 3
]

{ #category : 'tests' }
LmNetworkSimplexLayererTest >> testTotalLengthIsTheSmallestPossible [
	"On these thirty graphs, longest path layering misses the smallest length on twelve, short edges layering on two."

	| random |
	random := Random seed: 42.
	30 timesRepeat: [
		| graph |
		graph := self randomGraphFrom: random.
		self assert: (self lengthOf: graph in: (self layersOf: graph)) equals: (self smallestLengthOf: graph) ]
]
