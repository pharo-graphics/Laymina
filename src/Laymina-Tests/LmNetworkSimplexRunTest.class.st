"
I test `LmNetworkSimplexRun` step by step on seeded random graphs with uneven weights and minimum lengths: after every exchange, each tree edge is tight and its cut value equals the one computed from scratch, by splitting the tree at that edge.

## Design Rationale

- The cut values are computed here independently of the run (a search over the tree without the edge, then a sum over the connections crossing the cut), so an exchange that updates them incrementally is checked against a reference that shares no code with it.
"
Class {
	#name : 'LmNetworkSimplexRunTest',
	#superclass : 'TestCase',
	#instVars : [
		'level',
		'connections'
	],
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'helpers' }
LmNetworkSimplexRunTest >> assertCutValuesOf: aRun [

	aRun treeEdges do: [ :each | self assert: (aRun cutValueOf: each) equals: (self referenceCutValueOf: each in: aRun) ]
]

{ #category : 'helpers' }
LmNetworkSimplexRunTest >> assertTreeIsTightIn: aRun [

	aRun treeEdges do: [ :each |
		self
			assert: (aRun layers at: each value) - (aRun layers at: each key)
			equals: (level minimumLengthBetween: each key and: each value) ]
]

{ #category : 'helpers' }
LmNetworkSimplexRunTest >> referenceCutValueOf: aTreeEdge in: aRun [
	"Answer the cut value of aTreeEdge computed from scratch: add the weights of the connections going from the side of its tail to the side of its head and subtract those going back."

	| tailSide |
	tailSide := self tailSideOf: aTreeEdge in: aRun.
	^ connections inject: 0 into: [ :sum :each |
		  | fromTailSide |
		  fromTailSide := tailSide includes: each key.
		  fromTailSide = (tailSide includes: each value)
			  ifTrue: [ sum ]
			  ifFalse: [
				  fromTailSide
					  ifTrue: [ sum + (level weightBetween: each key and: each value) ]
					  ifFalse: [ sum - (level weightBetween: each key and: each value) ] ] ]
]

{ #category : 'helpers' }
LmNetworkSimplexRunTest >> runOnSeed: anInteger [
	"Answer a started run on the largest connected part of a random acyclic graph of 40 nodes and 90 edges, with weights from 1 to 4 and minimum lengths from 1 to 2, laid out first with the longest path layers. Keep its level and connections."

	| random graph part members run |
	random := Random seed: anInteger.
	graph := (LmSugiyamaBenchmark nodes: 40 edges: 90 seed: anInteger) graph.
	graph edges do: [ :each |
		each weight: (random nextInteger: 4).
		each minimumLength: (random nextInteger: 2) ].
	level := LmLevel childrenOf: graph.
	part := (LmNetworkSimplexLayerer new partsOf: level connections: level connections) detectMax: [ :each | each size ].
	members := IdentitySet withAll: part.
	connections := level connections select: [ :each | members includes: each key ].
	run := LmNetworkSimplexRun
		       on: level
		       nodes: part
		       connections: connections
		       layers: (LmLongestPathLayerer new layersOf: level connections: level connections).
	run start.
	^ run
]

{ #category : 'helpers' }
LmNetworkSimplexRunTest >> stepsOf: aRun do: aBlock [
	"Evaluate aBlock after each exchange of aRun until it is optimal, and answer the number of exchanges."

	| exchanges |
	exchanges := 0.
	[ exchanges < 10000 and: [ aRun step ] ] whileTrue: [
		exchanges := exchanges + 1.
		aBlock value ].
	^ exchanges
]

{ #category : 'helpers' }
LmNetworkSimplexRunTest >> tailSideOf: aTreeEdge in: aRun [
	"Answer the nodes reached from the tail of aTreeEdge through the other tree edges of aRun."

	| tailSide todo |
	tailSide := IdentitySet with: aTreeEdge key.
	todo := OrderedCollection with: aTreeEdge key.
	[ todo isEmpty ] whileFalse: [
		| node |
		node := todo removeLast.
		aRun treeEdges select: [ :each | each ~~ aTreeEdge and: [ each key == node or: [ each value == node ] ] ] thenDo: [ :each |
			| other |
			other := each key == node
				         ifTrue: [ each value ]
				         ifFalse: [ each key ].
			(tailSide includes: other) ifFalse: [
				tailSide add: other.
				todo add: other ] ] ].
	^ tailSide
]

{ #category : 'tests' }
LmNetworkSimplexRunTest >> testCutValuesStayExactAfterEachExchange [

	| exchanges |
	exchanges := 0.
	1 to: 5 do: [ :seed |
		| run |
		run := self runOnSeed: seed.
		self assertCutValuesOf: run.
		exchanges := exchanges + (self stepsOf: run do: [ self assertCutValuesOf: run ]) ].
	self assert: exchanges > 20
]

{ #category : 'tests' }
LmNetworkSimplexRunTest >> testOptimalRunHasNoNegativeCutValue [

	| run |
	run := self runOnSeed: 4.
	self stepsOf: run do: [ ].
	run treeEdges do: [ :each | self assert: (self referenceCutValueOf: each in: run) >= 0 ]
]

{ #category : 'tests' }
LmNetworkSimplexRunTest >> testTreeSpansThePartAfterEachExchange [

	| run nodeCount |
	run := self runOnSeed: 3.
	nodeCount := (connections
		              flatCollect: [ :each |
			              {
				              each key.
				              each value } ]
		              as: IdentitySet) size.
	self stepsOf: run do: [
		self assert: run treeEdges size equals: nodeCount - 1.
		self assert: (run treeEdges allSatisfy: [ :each | connections includes: each ]) ]
]

{ #category : 'tests' }
LmNetworkSimplexRunTest >> testTreeStaysTightAfterEachExchange [

	| exchanges |
	exchanges := 0.
	1 to: 5 do: [ :seed |
		| run |
		run := self runOnSeed: seed.
		self assertTreeIsTightIn: run.
		exchanges := exchanges + (self stepsOf: run do: [ self assertTreeIsTightIn: run ]) ].
	self assert: exchanges > 20
]
