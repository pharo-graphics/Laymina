"
I check `LmLayerCompaction` through `LmSugiyamaLayout` with `compactsLayers` on: a node below a short node moves up, a node below a tall node it faces stays, edges still point down, nodes do not overlap, and the left-to-right orientation compacts along its edges.
"
Class {
	#name : 'LmLayerCompactionTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmLayerCompactionTest >> layout [

	^ LmSugiyamaLayout new
		  layerGap: 40;
		  nodeGap: 20;
		  compactsLayers: true;
		  yourself
]

{ #category : 'private' }
LmLayerCompactionTest >> resultOf: aLayout tall: anExtent [
	"Short a and tall b side by side, c below a, d below b, e below c and d, and a long edge a -> e: a layered drawing whose first layer is as tall as b."

	| graph |
	graph := LmGraph new.
	graph layout: aLayout.
	graph router: LmPolylineRouter new.
	#( #a #c #d #e ) do: [ :each | graph addNode: each extent: 40 @ 20 ].
	graph addNode: #b extent: anExtent.
	#( #( #a #c ) #( #b #d ) #( #c #e ) #( #d #e ) #( #a #e ) ) do: [ :pair | graph addEdgeFromModel: pair first toModel: pair last ].
	^ graph computeLayout
]

{ #category : 'tests' }
LmLayerCompactionTest >> testANodeMovesUpUnderAShortNode [

	| result |
	result := self resultOf: self layout tall: 40 @ 200.
	self assert: (result boundsOfModel: #c) top - (result boundsOfModel: #a) bottom equals: 40
]

{ #category : 'tests' }
LmLayerCompactionTest >> testANodeStaysBelowATallNodeItFaces [

	| result |
	result := self resultOf: self layout tall: 40 @ 200.
	self assert: (result boundsOfModel: #d) top - (result boundsOfModel: #b) bottom >= 40
]

{ #category : 'tests' }
LmLayerCompactionTest >> testEveryEdgeStillPointsDown [

	| result |
	result := self resultOf: self layout tall: 40 @ 200.
	#( #( #a #c ) #( #b #d ) #( #c #e ) #( #d #e ) #( #a #e ) ) do: [ :pair |
		self assert: (result boundsOfModel: pair last) top > (result boundsOfModel: pair first) bottom ]
]

{ #category : 'tests' }
LmLayerCompactionTest >> testLeftRightCompactsAlongTheEdges [

	| result |
	result := self
		          resultOf: (self layout
			           orientation: #leftRight;
			           yourself)
		          tall: 200 @ 20.
	self assert: (result boundsOfModel: #c) left - (result boundsOfModel: #a) right equals: 40
]

{ #category : 'tests' }
LmLayerCompactionTest >> testNoNodesOverlap [

	| result boxes |
	result := self resultOf: self layout tall: 40 @ 200.
	boxes := #( #a #b #c #d #e ) collect: [ :each | result boundsOfModel: each ].
	1 to: boxes size do: [ :i | i + 1 to: boxes size do: [ :j | self deny: ((boxes at: i) intersects: (boxes at: j)) ] ]
]

{ #category : 'tests' }
LmLayerCompactionTest >> testWithoutCompactionLayersAreRows [

	| result |
	result := self
		          resultOf: (self layout
			           compactsLayers: false;
			           yourself)
		          tall: 40 @ 200.
	self assert: (result boundsOfModel: #c) top equals: (result boundsOfModel: #d) top.
	self assert: (result boundsOfModel: #c) top - (result boundsOfModel: #b) bottom >= 40
]
